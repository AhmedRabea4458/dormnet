package com.dormnet.dormnet_mini

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.TrafficStats
import android.net.Uri
import android.net.wifi.WifiInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone
import java.util.UUID
import kotlin.math.abs

/** بروفايل شبكة محفوظة، مُزامَن من Flutter (المعرّف + الاسم فقط). */
data class SavedNetwork(val id: Int, val name: String)

class TrafficMonitoringService : Service() {

    companion object {
        const val CHANNEL_ID = "dormnet_traffic_monitoring_channel"
        const val NOTIFICATION_ID = 1001

        /** Separate channel: classification prompts are not "silent" service info. */
        const val CLASSIFICATION_CHANNEL_ID = "dormnet_classification_channel"
        const val CLASSIFICATION_NOTIFICATION_ID = 1002

        const val ACTION_START = "com.dormnet.dormnet_mini.action.START"
        const val ACTION_STOP  = "com.dormnet.dormnet_mini.action.STOP"

        /** Activity action: "Add new" notification button — opens Add Network flow. */
        const val ACTION_OPEN_ADD_NETWORK = "com.dormnet.dormnet_mini.action.OPEN_ADD_NETWORK"

        /** Activity action: "Choose network" notification button — opens network picker. */
        const val ACTION_CHOOSE_NETWORK = "com.dormnet.dormnet_mini.action.CHOOSE_NETWORK"

        const val EXTRA_NETWORK_NAME = "extra_network_name"
        const val EXTRA_NETWORK_ID = "extra_network_id"
        const val EXTRA_SSID = "extra_ssid"

        /**
         * The connection-period id stamped into every classification notification
         * intent. Flutter reads it on the other side and refuses to apply the
         * decision to a *different* period that started in the meantime.
         */
        const val EXTRA_PERIOD_ID = "extra_period_id"

        /** SharedPreferences file name for all DormNet native state. */
        const val PREFS_NAME = "dormnet_monitoring_prefs"

        /** Key for the live-checkpoint JSON object (current in-progress session). */
        const val KEY_CHECKPOINT = "live_checkpoint"

        /** Key for the pending-sessions JSON array (completed, not yet synced to Drift). */
        const val KEY_PENDING_SESSIONS = "pending_sessions"

        /**
         * Key for the current Wi-Fi state snapshot (polled by Flutter).
         *
         * Value is a JSON object:
         *   { "connected": bool, "ssid": string|null }
         *
         * ssid is null when connected but SSID is unavailable (location permission
         * denied at runtime, or Android redacts it).
         */
        const val KEY_WIFI_STATE = "wifi_state"

        /**
         * Key for the user-confirmed network assignment of the *current* native
         * session segment.
         *
         * Value is a JSON object:
         *   { "uuid": string, "networkId": int|null }
         *
         * Flutter writes this only after an explicit user confirmation, via the
         * `assignSessionNetwork` MethodChannel call. The native service reads it
         * when finalizing a segment so the completed pending entry carries the
         * assignment into Drift. `networkId` refers to the Drift `networks.id`
         * row — native code never interprets it.
         */
        const val KEY_ACTIVE_ASSIGNMENT = "active_session_assignment"

        /**
         * Saved network profiles mirrored from Flutter, as a JSON array:
         *   [ { "id": int, "name": string } ]
         *
         * The service needs them to build notification actions ("Use DormNet"),
         * because the Drift database is only reachable from Flutter. Native
         * code never decides anything on its own — the list only labels the
         * buttons of an explicit user choice.
         */
        const val KEY_SAVED_NETWORKS = "saved_networks"

        /** Connection period the user was last notified about (suppresses duplicates). */
        const val KEY_NOTIFIED_PERIOD = "notified_period"

        /** Bumped whenever a new connection period starts, for diagnostics. */
        const val KEY_PERIOD_COUNTER = "period_counter"

        /**
         * Last event produced by a notification action while Flutter may or may
         * not be attached. Kept until Flutter consumes it, so a decision made in
         * the background is not lost.
         */
        @Volatile
        private var pendingUiAction: String? = null

        /** Set by MainActivity while the Flutter engine is attached. */
        @Volatile
        private var uiActionListener: ((String) -> Unit)? = null

        @JvmStatic
        fun setUiActionListener(listener: ((String) -> Unit)?) {
            uiActionListener = listener
        }

        /** Returns and clears the pending event, if any. */
        @JvmStatic
        fun consumeUiAction(): String? {
            val value = pendingUiAction
            pendingUiAction = null
            return value
        }

        /** Log tag for Wi-Fi detection diagnostics. */
        private const val TAG = "DormNetWifi"

        /** Sampling interval in milliseconds. */
        private const val SAMPLE_INTERVAL_MS = 3_000L

        /** Result of reading Wi-Fi interface counters without masking unavailability. */
        sealed class TrafficCounterReading {
            data class Available(val rxBytes: Long, val txBytes: Long) : TrafficCounterReading()
            data class Unavailable(val reason: String) : TrafficCounterReading()
        }

        /**
         * Reads `wlan0` interface counters safely across Android API levels.
         *
         * `TrafficStats.getRxBytes(String)` / `getTxBytes(String)` are only
         * public/supported starting on Android 12 (API 31 / `Build.VERSION_CODES.S`).
         * Below API 31, or when counters return `UNSUPPORTED` / negative values or
         * throw a security/runtime exception, this returns [TrafficCounterReading.Unavailable]
         * instead of substituting `0L` or total-device counters.
         */
        @JvmStatic
        fun readWlanTrafficCounter(sdkInt: Int = Build.VERSION.SDK_INT): TrafficCounterReading {
            if (sdkInt < Build.VERSION_CODES.S) {
                return TrafficCounterReading.Unavailable("api_unsupported")
            }

            return try {
                val rx = TrafficStats.getRxBytes("wlan0")
                val tx = TrafficStats.getTxBytes("wlan0")
                val valid = rx != TrafficStats.UNSUPPORTED.toLong() &&
                    tx != TrafficStats.UNSUPPORTED.toLong() &&
                    rx >= 0L &&
                    tx >= 0L
                if (valid) {
                    TrafficCounterReading.Available(rx, tx)
                } else {
                    TrafficCounterReading.Unavailable("unsupported")
                }
            } catch (_: SecurityException) {
                TrafficCounterReading.Unavailable("permission_denied")
            } catch (_: Exception) {
                TrafficCounterReading.Unavailable("read_error")
            }
        }

        /**
         * Maximum tolerated divergence between wall-clock elapsed time and
         * monotonic [SystemClock.elapsedRealtime] across an unmonitored gap.
         * Larger drift indicates a manual/NTP clock jump during downtime.
         */
        private const val MAX_CLOCK_DRIFT_MS = 60_000L

        @Volatile
        var isRunning: Boolean = false
            private set

        /**
         * The live service instance, if any. MainActivity uses this to perform
         * split/stop operations synchronously for MethodChannel calls (avoids
         * racing an asynchronous intent round-trip).
         */
        @Volatile
        var instance: TrafficMonitoringService? = null
            private set

        /** Reads the monotonic OS boot counter, or -1 if unavailable. */
        @JvmStatic
        fun readBootCount(context: Context): Int {
            return try {
                Settings.Global.getInt(
                    context.contentResolver,
                    Settings.Global.BOOT_COUNT,
                    -1,
                )
            } catch (_: Exception) {
                -1
            }
        }

        /** Epoch-ms of the first Africa/Cairo midnight strictly after [epochMs]. */
        @JvmStatic
        fun firstCairoMidnightAfter(epochMs: Long): Long {
            val calendar = Calendar.getInstance(TimeZone.getTimeZone("Africa/Cairo"))
            calendar.timeInMillis = epochMs
            calendar.add(Calendar.DAY_OF_YEAR, 1)
            calendar.set(Calendar.HOUR_OF_DAY, 0)
            calendar.set(Calendar.MINUTE, 0)
            calendar.set(Calendar.SECOND, 0)
            calendar.set(Calendar.MILLISECOND, 0)
            return calendar.timeInMillis
        }

        /**
         * Unified assignment lookup for [uuid].
         *
         * Prefers [KEY_ACTIVE_ASSIGNMENT] when it explicitly matches [uuid]
         * (including an explicit `null`), and otherwise falls back to the
         * `networkId` embedded inside the matching [checkpoint] so recovery,
         * `getActiveSession`, and finalization never diverge.
         */
        @JvmStatic
        fun resolveAssignedNetworkId(
            context: Context,
            uuid: String,
            checkpoint: JSONObject? = null,
        ): Int? {
            if (uuid.isEmpty()) return null
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

            val rawAssign = prefs.getString(KEY_ACTIVE_ASSIGNMENT, null)
            if (rawAssign != null) {
                try {
                    val obj = JSONObject(rawAssign)
                    if (obj.optString("uuid", "") == uuid) {
                        return if (obj.isNull("networkId")) null else obj.getInt("networkId")
                    }
                } catch (_: Exception) {
                    // Fall through to checkpoint embedded value.
                }
            }

            val cp = checkpoint ?: SessionCheckpointStore(context).readJson()
            if (cp != null && cp.optString("uuid", "") == uuid && !cp.isNull("networkId")) {
                return try {
                    cp.getInt("networkId")
                } catch (_: Exception) {
                    null
                }
            }

            return null
        }

        /** Reads the confirmed Drift network id for [uuid], if still current. */
        @JvmStatic
        fun readAssignedNetworkId(context: Context, uuid: String): Int? =
            resolveAssignedNetworkId(context, uuid)

        /**
         * Atomically records an explicit user confirmation for [uuid] ONLY if
         * [uuid] still matches the active live session and stored checkpoint.
         *
         * Prevents a stale confirmation (from before a split, midnight rotation,
         * or service restart) from overwriting the new segment's assignment, and
         * keeps [KEY_ACTIVE_ASSIGNMENT] and [KEY_CHECKPOINT] in sync.
         */
        @JvmStatic
        fun assignActiveSessionNetwork(
            context: Context,
            uuid: String,
            networkId: Int?,
        ): Boolean {
            if (uuid.isEmpty() || !isRunning) return false

            val live = instance
            if (live != null && (!live.sessionActive || live.sessionUuid != uuid)) {
                return false
            }

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val rawCheckpoint = prefs.getString(KEY_CHECKPOINT, null) ?: return false
            val cp = try {
                JSONObject(rawCheckpoint)
            } catch (_: Exception) {
                return false
            }
            if (cp.optString("uuid", "") != uuid) {
                return false
            }

            val assignmentObj = JSONObject().apply {
                put("uuid", uuid)
                put("networkId", networkId ?: JSONObject.NULL)
            }
            cp.put("networkId", networkId ?: JSONObject.NULL)

            return prefs.edit()
                .putString(KEY_ACTIVE_ASSIGNMENT, assignmentObj.toString())
                .putString(KEY_CHECKPOINT, cp.toString())
                .commit()
        }

        /** Stores the explicit user confirmation for [uuid]. */
        @JvmStatic
        fun writeAssignedNetworkId(context: Context, uuid: String, networkId: Int?) {
            assignActiveSessionNetwork(context, uuid, networkId)
        }

        /** Clears the assignment only if it belongs to [uuid]. */
        @JvmStatic
        fun clearAssignedNetworkId(context: Context, uuid: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_ACTIVE_ASSIGNMENT, null) ?: return
            val matches = try {
                val storedUuid = JSONObject(raw).optString("uuid", "")
                storedUuid.isEmpty() || storedUuid == uuid
            } catch (_: Exception) {
                true // corrupt value — drop it
            }
            if (matches) prefs.edit().remove(KEY_ACTIVE_ASSIGNMENT).commit()
        }

        /** Reads the saved profiles mirrored by Flutter, newest write wins. */
        @JvmStatic
        fun readSavedNetworks(context: Context): List<SavedNetwork> {
            val raw = context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_SAVED_NETWORKS, null) ?: return emptyList()
            return try {
                val arr = JSONArray(raw)
                buildList {
                    for (i in 0 until arr.length()) {
                        val item = arr.optJSONObject(i) ?: continue
                        val id = item.optInt("id", Int.MIN_VALUE)
                        val name = item.optString("name", "")
                        if (id != Int.MIN_VALUE && name.isNotEmpty()) {
                            add(SavedNetwork(id, name))
                        }
                    }
                }
            } catch (_: Exception) {
                emptyList()
            }
        }

        /** Stores the profile list mirrored from Flutter. */
        @JvmStatic
        fun writeSavedNetworks(context: Context, json: String) {
            context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_SAVED_NETWORKS, json)
                .apply()
        }

        /** Removes the "classify this connection" prompt, if one is showing. */
        @JvmStatic
        fun cancelClassificationNotification(context: Context) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(CLASSIFICATION_NOTIFICATION_ID)
        }

        /**
         * Recovers a checkpointed session that was never finalized (process died
         * before normal teardown, including before a START_STICKY restart).
         *
         * Performs safe two-record recovery:
         * 1. Preserves the confirmed pre-interruption session using its last
         *    checkpointed measurements, timestamp, and unified assignment.
         * 2. Creates a separate `Unassigned (Recovered)` record ONLY when
         *    monotonic measurement and reporting-period continuity are positively
         *    established (matching OS bootCount, monotonic elapsedRealtime,
         *    bounded wall-clock drift, same Africa/Cairo reporting day, valid
         *    non-negative monotonic wlan0 deltas, and plausible physical rate).
         *    Uncertain gap usage is never attributed to the old network or old
         *    connection period.
         *
         * Commits queue updates and checkpoint clearing atomically in a single
         * synchronous Editor.commit() so confirmed records are never lost.
         *
         * @return true when a valid stale checkpoint was durably recovered.
         */
        @JvmStatic
        fun recoverStaleCheckpoint(context: Context): Boolean {
            if (isRunning) return false // live in-memory session — never touch it

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_CHECKPOINT, null) ?: return false

            val cp = try {
                JSONObject(raw)
            } catch (_: Exception) {
                prefs.edit().remove(KEY_CHECKPOINT).commit()
                return false
            }

            val uuid = cp.optString("uuid", "")
            val startMs = cp.optLong("startTimeMs", 0L)
            if (uuid.isEmpty() || startMs <= 0L) {
                val editor = prefs.edit().remove(KEY_CHECKPOINT)
                if (uuid.isNotEmpty()) {
                    val rawAssign = prefs.getString(KEY_ACTIVE_ASSIGNMENT, null)
                    if (rawAssign != null) {
                        val matches = try {
                            JSONObject(rawAssign).optString("uuid", "") == uuid
                        } catch (_: Exception) {
                            true
                        }
                        if (matches) editor.remove(KEY_ACTIVE_ASSIGNMENT)
                    }
                }
                editor.commit()
                return false
            }

            val rawLastMs = if (cp.has("lastCheckpointMs")) {
                cp.optLong("lastCheckpointMs", -1L)
            } else {
                -1L
            }
            val hasValidLastMs = rawLastMs >= startMs && rawLastMs > 0L
            // Never fabricate duration up to recovery time when lastCheckpointMs is absent.
            val endMs = if (hasValidLastMs) rawLastMs else startMs
            val download = cp.optLong("accumulatedDownload", 0L).coerceAtLeast(0L)
            val upload = cp.optLong("accumulatedUpload", 0L).coerceAtLeast(0L)
            val baseRx = cp.optLong("baselineRx", -1L)
            val baseTx = cp.optLong("baselineTx", -1L)
            val resolvedNetworkId = resolveAssignedNetworkId(context, uuid, cp)

            // Record 1: Confirmed pre-interruption session finalized up to last checkpoint.
            val interruptedEntry = JSONObject().apply {
                put("uuid", uuid)
                put("networkName", cp.optString("networkName", "Wi-Fi"))
                put("startTimeMs", startMs)
                put("endTimeMs", endMs)
                put("durationSeconds", ((endMs - startMs) / 1_000L).coerceAtLeast(0L).toInt())
                put("downloadBytes", download)
                put("uploadBytes", upload)
                put("totalBytes", download + upload)
                put("networkId", resolvedNetworkId ?: JSONObject.NULL)
                put("periodId", cp.optString("periodId", ""))
            }

            // Record 2: Evaluate strict monotonic continuity for interruption gap recovery.
            val recoveryMs = System.currentTimeMillis()
            val currentElapsedMs = SystemClock.elapsedRealtime()
            val currentBootCount = readBootCount(context)
            val cpBootCount = if (cp.has("bootCount")) cp.optInt("bootCount", -1) else -1
            val cpElapsedMs = if (cp.has("checkpointElapsedRealtimeMs")) {
                cp.optLong("checkpointElapsedRealtimeMs", -1L)
            } else {
                -1L
            }

            val sameBootProven = cpBootCount >= 0 &&
                currentBootCount >= 0 &&
                cpBootCount == currentBootCount &&
                cpElapsedMs > 0L &&
                currentElapsedMs >= cpElapsedMs

            val wallGapMs = if (hasValidLastMs) recoveryMs - rawLastMs else -1L
            val monoGapMs = if (sameBootProven) currentElapsedMs - cpElapsedMs else -1L
            val clockConsistent = hasValidLastMs &&
                wallGapMs >= 0L &&
                monoGapMs >= 0L &&
                abs(wallGapMs - monoGapMs) <= MAX_CLOCK_DRIFT_MS

            // Preserve reporting-period semantics: never fabricate a single cross-day gap record.
            val sameReportingDay = hasValidLastMs &&
                recoveryMs < firstCairoMidnightAfter(rawLastMs)

            var recoveredEntry: JSONObject? = null

            if (sameBootProven && clockConsistent && sameReportingDay && baseRx >= 0L && baseTx >= 0L) {
                val reading = readWlanTrafficCounter()
                if (reading is TrafficCounterReading.Available) {
                    val deltaRx = reading.rxBytes - baseRx
                    val deltaTx = reading.txBytes - baseTx

                    if (deltaRx >= 0L && deltaTx >= 0L && (deltaRx + deltaTx) > 0L) {
                        val durationSeconds = (monoGapMs / 1_000L).coerceAtLeast(1L)
                        // Max physical rate: 150 MB/s + 50 MB burst threshold
                        val maxAllowed = 50L * 1024L * 1024L + durationSeconds * 150L * 1024L * 1024L

                        if (deltaRx <= maxAllowed && deltaTx <= maxAllowed) {
                            recoveredEntry = JSONObject().apply {
                                put("uuid", "${uuid}_recovered")
                                put("networkName", "Unassigned (Recovered)")
                                put("startTimeMs", rawLastMs)
                                put("endTimeMs", recoveryMs)
                                put("durationSeconds", durationSeconds.toInt())
                                put("downloadBytes", deltaRx)
                                put("uploadBytes", deltaTx)
                                put("totalBytes", deltaRx + deltaTx)
                                put("networkId", JSONObject.NULL) // Strictly Unassigned
                                put("periodId", "")               // Never tied to pre-interruption period
                            }
                            Log.i(TAG, "Recovered untracked usage delta during interruption: rx=$deltaRx, tx=$deltaTx")
                        }
                    }
                }
            }

            // Atomic persistence: append to pending queue first and clear checkpoint in one commit.
            val rawPending = prefs.getString(KEY_PENDING_SESSIONS, "[]")
            val pendingArray = try { JSONArray(rawPending) } catch (_: Exception) { JSONArray() }

            val existingUuids = HashSet<String>()
            for (i in 0 until pendingArray.length()) {
                val item = pendingArray.optJSONObject(i)
                if (item != null) existingUuids.add(item.optString("uuid", ""))
            }

            if (!existingUuids.contains(uuid)) {
                pendingArray.put(interruptedEntry)
            }

            if (recoveredEntry != null) {
                val recUuid = recoveredEntry.optString("uuid", "")
                if (recUuid.isNotEmpty() && !existingUuids.contains(recUuid)) {
                    pendingArray.put(recoveredEntry)
                }
            }

            val editor = prefs.edit()
                .putString(KEY_PENDING_SESSIONS, pendingArray.toString())
                .remove(KEY_CHECKPOINT)

            val rawAssign = prefs.getString(KEY_ACTIVE_ASSIGNMENT, null)
            if (rawAssign != null) {
                val assignMatches = try {
                    val assignUuid = JSONObject(rawAssign).optString("uuid", "")
                    assignUuid.isEmpty() || assignUuid == uuid
                } catch (_: Exception) {
                    true
                }
                if (assignMatches) {
                    editor.remove(KEY_ACTIVE_ASSIGNMENT)
                }
            }

            return editor.commit()
        }

        @JvmStatic
        fun removePendingSessions(context: Context, uuids: Set<String>): Int =
            PendingSessionQueue(context).remove(uuids)
    }

    // ── Handler / sampling ──────────────────────────────────────────────────

    private val pendingQueue by lazy { PendingSessionQueue(this) }
    private val checkpointStore by lazy { SessionCheckpointStore(this) }
    private val classificationNotifier by lazy { ClassificationNotifier(this) }

    private val handler = Handler(Looper.getMainLooper())

    private val sampleRunnable = object : Runnable {
        override fun run() {
            if (isRunning) {
                // A session never spans local midnight: finalize the previous
                // day first, then start a new segment for the new day.
                rotateSessionAtMidnightIfNeeded()
                takeSample()
                handler.postDelayed(this, SAMPLE_INTERVAL_MS)
            }
        }
    }

    // ── Session state ───────────────────────────────────────────────────────

    private var currentNetworkName: String = "Wi-Fi"
    private var sessionUuid: String = ""

    /**
     * True only while a live traffic segment exists.
     *
     * A segment exists only while the device is on Wi-Fi: disconnecting
     * finalizes it, and no new one starts until the next connection. Every
     * sampling/checkpoint path must respect this so an offline period can never
     * accumulate traffic or create a fake session.
     */
    private var sessionActive: Boolean = false

    /**
     * Identity of the current Wi-Fi connection period.
     *
     * Starts when the device joins a network (or the service starts while
     * connected) and is replaced on every disconnect / SSID change. Segments
     * created inside one period share this id, which is what lets the History
     * screen keep "Wi-Fi A 10:00–11:00" and "Wi-Fi A 14:00–15:00" apart even
     * when both are unassigned.
     */
    private var currentPeriodId: String = ""

    /** Epoch-ms of session start. */
    private var sessionStartMs: Long = 0L

    /**
     * Baseline counter values captured at session start (or after a counter reset
     * or resumption from unavailable readings). `-1L` means no valid baseline exists.
     */
    private var baselineRx: Long = -1L
    private var baselineTx: Long = -1L

    /** True only when [baselineRx]/[baselineTx] came from a valid counter reading. */
    private var hasValidBaseline: Boolean = false

    /** Tracks whether the most recent counter reading was available. */
    private var measurementAvailable: Boolean = true

    /** Accumulated bytes since session start (excluding the current unsaved delta). */
    private var accumulatedDownload: Long = 0L
    private var accumulatedUpload: Long = 0L

    // ── NetworkCallback ─────────────────────────────────────────────────────

    /**
     * Guards against double-registration across repeated onStartCommand calls
     * (START_STICKY restart) or concurrent intents.
     */
    @Volatile
    private var isCallbackRegistered = false

    /**
     * The Wi-Fi network the callback is currently tracking, or null when
     * disconnected.
     *
     * Required for correct Wi-Fi A → B transitions: onLost() for the old
     * network can arrive AFTER onCapabilitiesChanged() for the new one.
     * Without this tracking, a transition would briefly (or permanently)
     * report "disconnected" while the device is actually on Wi-Fi B.
     */
    @Volatile
    private var currentWifiNetwork: Network? = null

    /** Last persisted state, used to suppress duplicate writes. */
    @Volatile
    private var lastPersistedConnected: Boolean? = null

    @Volatile
    private var lastPersistedSsid: String? = null

    /** Last observed Wi-Fi connection state, used to detect transitions. */
    private var lastWifiConnected: Boolean = false

    /** Last observed Wi-Fi SSID (null while disconnected or redacted). */
    private var lastDetectedSsid: String? = null

    /**
     * Last non-null SSID of the current connection.
     *
     * Android may redact the SSID for individual capability updates (screen
     * off, permission timing, driver quirks): the sequence "Home" → null →
     * "Home" is *one* network, not a change. Only a different non-null name is
     * a real identity change and may start a new connection period.
     */
    private var lastKnownSsid: String? = null

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {

        override fun onAvailable(network: Network) {
            // A Wi-Fi network became available; track it. SSID arrives with
            // the follow-up onCapabilitiesChanged.
            currentWifiNetwork = network
        }

        override fun onCapabilitiesChanged(
            network: Network,
            networkCapabilities: NetworkCapabilities
        ) {
            val isWifi = networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            if (!isWifi) return          // ignore non-Wi-Fi capability updates

            currentWifiNetwork = network
            val ssid = readSsid(networkCapabilities)
            onWifiStateChanged(connected = true, ssid = ssid)
        }

        override fun onLost(network: Network) {
            // Only react if the network we lost is the one we are tracking.
            // During a Wi-Fi A → B transition, onLost(A) may fire after
            // onAvailable(B)/onCapabilitiesChanged(B) — losing A must not
            // report a disconnection.
            if (network != currentWifiNetwork) return

            currentWifiNetwork = null
            onWifiStateChanged(connected = false, ssid = null)
        }

        override fun onUnavailable() {
            currentWifiNetwork = null
            onWifiStateChanged(connected = false, ssid = null)
        }
    }

    /**
     * Handles a Wi-Fi connection/SSID transition.
     *
     * Persists the new state for Flutter and closes the current segment on
     * every identity change — classified or not — because each connection
     * period must stay independently identifiable (Task 7.6B). Monitoring
     * itself keeps running; the Foreground Service is never stopped because of
     * a Wi-Fi change.
     */
    private fun onWifiStateChanged(connected: Boolean, ssid: String?) {
        val changed = connected != lastWifiConnected || ssid != lastDetectedSsid

        // A new period starts when:
        // 1. Wi-Fi was disconnected and is now connected (new connection, any SSID)
        // 2. Wi-Fi was connected to one SSID and now a different non-null SSID (roaming)
        // 3. Wi-Fi is disconnecting
        // NOT when the SSID is temporarily redacted (null) or becomes readable
        // again: that is still the same physical connection.
        val newConnection = connected && !lastWifiConnected
        val ssidChanged = connected &&
            !newConnection &&
            ssid != null &&
            lastKnownSsid != null &&
            ssid != lastKnownSsid
        val identityChanged = changed && (!connected || newConnection || ssidChanged)

        lastWifiConnected = connected
        lastDetectedSsid = ssid
        if (ssid != null) lastKnownSsid = ssid
        if (!connected) lastKnownSsid = null
        persistWifiState(connected = connected, ssid = ssid)

        if (!changed || !isRunning) return
        writeCheckpoint()
        if (!identityChanged) return

        // A new period starts when we join a network; a disconnect ends the
        // current one. The id must be in place *before* the next segment is
        // created, so it is passed into the split.
        val nextPeriodId = if (connected) UUID.randomUUID().toString() else ""

        Log.i(
            TAG,
            "Wi-Fi identity changed (connected=$connected) — closing segment of period $currentPeriodId"
        )
        splitCurrentSession(
            nextPeriodId = nextPeriodId,
            startNewSession = connected
        )
        if (!connected) {
            cancelClassificationNotification(this)
            classificationNotifier.clearNotifiedPeriod()
        } else {
            maybeNotifyClassification(ssid)
        }
    }


    /**
     * Reads the SSID from the given [NetworkCapabilities].
     *
     * Returns null if:
     * - The device is on API < 29 (transportInfo not available; use legacy path).
     * - WifiInfo is null (possible in some edge cases).
     * - The SSID string is "<unknown ssid>" (Android returns this when location
     *   permission is not granted at runtime).
     * - The SSID is blank after stripping surrounding quotes.
     *
     * On API < 29 we cannot read SSID from NetworkCapabilities, so we always
     * return null and let the Flutter side use getWifiInfo() instead.
     */
    private fun readSsid(networkCapabilities: NetworkCapabilities): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            // API 24–28: transportInfo was added in Q; fall back to null.
            // The SSID can still be read from WifiManager in MainActivity.
            return null
        }

        val wifiInfo = networkCapabilities.transportInfo as? WifiInfo ?: return null
        val raw = wifiInfo.ssid ?: return null
        val stripped = raw.removeSurrounding("\"")
        // "<unknown ssid>" (any casing — some OEMs differ) means Android
        // redacted the SSID (location permission denied). Hidden networks
        // still report their SSID when readable; otherwise Android also
        // returns <unknown ssid>, which is handled the same way.
        return if (stripped.isBlank() || stripped.equals("<unknown ssid>", ignoreCase = true)) {
            null
        } else {
            stripped
        }
    }

    /**
     * Writes the current Wi-Fi state to SharedPreferences so Flutter can
     * poll it via the [KEY_WIFI_STATE] MethodChannel call.
     *
     * Duplicate no-op writes are suppressed: onCapabilitiesChanged fires
     * every few seconds (signal-strength updates), and rewriting identical
     * state each time would needlessly churn disk I/O.
     */
    private fun persistWifiState(connected: Boolean, ssid: String?) {
        if (connected == lastPersistedConnected && ssid == lastPersistedSsid) return

        lastPersistedConnected = connected
        lastPersistedSsid = ssid

        val obj = JSONObject().apply {
            put("connected", connected)
            put("ssid", ssid ?: JSONObject.NULL)
        }
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_WIFI_STATE, obj.toString())
            .apply()
    }

    // ── Lifecycle ───────────────────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
        registerNetworkCallback()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: ACTION_START

        if (action == ACTION_STOP) {
            stopMonitoring()
            return START_NOT_STICKY
        }

        // A null intent means the system restarted the service (START_STICKY)
        // after an unexpected process death. Physical network continuity across
        // an unmonitored outage cannot be proven (NetworkCallback was dead, and
        // SSID alone is never proof of physical continuity), so we finalize the
        // pre-interruption checkpoint safely and start a fresh unassigned
        // monitoring segment with re-anchored counters.
        if (intent == null) {
            startMonitoring(notifyForStickyRestart = true)
            return START_STICKY
        }

        startMonitoring(notifyForStickyRestart = false)
        return START_STICKY
    }

    override fun onDestroy() {
        // Service was killed externally (OOM killer, force-stop, etc.)
        // Capture the final delta and finalise the current session so data is
        // not lost between the last sample and teardown.
        if (isRunning && sessionActive) {
            takeSample()
            finalizeCurrentSession()
        }
        isRunning = false
        sessionActive = false
        handler.removeCallbacks(sampleRunnable)
        unregisterNetworkCallback()
        cancelClassificationNotification(this)
        instance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // ── Synchronous controls for MainActivity (MethodChannel) ───────────────

    /** Stops and finalizes the session synchronously. */
    fun stopMonitoringNow(): Boolean {
        if (!isRunning) return false
        stopMonitoring()
        return true
    }

    /**
     * Closes the current (unassigned) segment and immediately starts a new
     * one, so a user confirmation only classifies traffic from this point on.
     */
    fun splitSessionNow(): Boolean {
        if (!isRunning || !sessionActive) return false
        splitCurrentSession()
        return true
    }

    /** Re-writes the checkpoint immediately (e.g. after an assignment change). */
    fun refreshCheckpointNow() {
        if (isRunning && sessionActive) writeCheckpoint()
    }

    // ── NetworkCallback registration ────────────────────────────────────────

    private fun registerNetworkCallback() {
        if (isCallbackRegistered) return          // idempotent

        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .build()

            // Explicit handler (the main-thread Handler also drives sampling)
            // so callbacks are always delivered on the main looper, regardless
            // of which thread onCreate happens to run on.
            cm.registerNetworkCallback(request, networkCallback, handler)
            isCallbackRegistered = true

            // Seed the initial Wi-Fi state so Flutter has a value immediately.
            seedInitialWifiState(cm)
        } catch (e: SecurityException) {
            // Missing/revoked permission for network callback registration.
            Log.w(TAG, "NetworkCallback registration denied (SecurityException)", e)
            isCallbackRegistered = false
        } catch (e: Exception) {
            // Registration can fail in edge cases (e.g. during low-memory restart).
            // Log silently; sampling still works without the callback.
            Log.w(TAG, "NetworkCallback registration failed", e)
            isCallbackRegistered = false
        }
    }

    private fun unregisterNetworkCallback() {
        if (!isCallbackRegistered) return

        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.unregisterNetworkCallback(networkCallback)
        } catch (_: Exception) {
            // Safe to ignore — service is stopping anyway.
        } finally {
            isCallbackRegistered = false
        }
    }

    /**
     * Reads the current Wi-Fi state at startup and writes it to SharedPreferences
     * so Flutter gets a valid value before the first callback fires.
     */
    private fun seedInitialWifiState(cm: ConnectivityManager) {
        val network = cm.activeNetwork
        val capabilities = cm.getNetworkCapabilities(network)
        val isWifi = capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true

        val ssid = if (capabilities != null && isWifi) readSsid(capabilities) else null
        lastWifiConnected = isWifi
        lastDetectedSsid = ssid
        lastKnownSsid = ssid
        persistWifiState(connected = isWifi, ssid = ssid)
    }

    // ── Start / Stop / Split ────────────────────────────────────────────────

    private fun startMonitoring(notifyForStickyRestart: Boolean = false) {
        if (isRunning) return          // idempotent

        // Finalize any stale checkpoint left behind by an unexpected process
        // death (preserving confirmed pre-interruption usage and keeping any
        // eligible same-boot interruption delta strictly Unassigned) before
        // opening a fresh unassigned monitoring segment.
        if (TrafficMonitoringService.recoverStaleCheckpoint(this)) {
            Log.i(TAG, "Recovered stale checkpoint before starting a fresh session")
        }

        isRunning = true

        // A fresh start (including after a START_STICKY restart) on an already
        // connected network opens a new unassigned connection period with a new
        // UUID and fresh counter baselines. When Wi-Fi is off no session may be
        // created: the service keeps running and starts one on next connection.
        if (lastWifiConnected) {
            beginSession(UUID.randomUUID().toString())
            if (notifyForStickyRestart) {
                classificationNotifier.clearNotifiedPeriod()
                maybeNotifyClassification(lastDetectedSsid)
            }
        } else {
            sessionActive = false
            sessionUuid = ""
            currentPeriodId = ""
            clearCheckpoint()
        }

        val notification = buildNotification(formatStats(0L, 0L))
        startForegroundCompat(notification)

        handler.post(sampleRunnable)
    }

    /** Initializes a brand-new session segment (uuid, counters, checkpoint). */
    private fun beginSession(periodId: String = currentPeriodId) {
        sessionUuid = UUID.randomUUID().toString()
        sessionActive = true
        currentPeriodId = periodId
        sessionStartMs = System.currentTimeMillis()
        accumulatedDownload = 0L
        accumulatedUpload = 0L

        when (val reading = readWlanTrafficCounter()) {
            is TrafficCounterReading.Available -> {
                baselineRx = reading.rxBytes
                baselineTx = reading.txBytes
                hasValidBaseline = true
                measurementAvailable = true
            }
            is TrafficCounterReading.Unavailable -> {
                baselineRx = -1L
                baselineTx = -1L
                hasValidBaseline = false
                measurementAvailable = false
                Log.w(TAG, "Traffic counters unavailable at session start: ${reading.reason}")
            }
        }

        writeCheckpoint()
    }

    /**
     * Ends the current segment and starts a fresh one without interrupting
     * traffic sampling or the Foreground Service.
     *
     * The final delta is sampled exactly once, *before* the segment is closed,
     * and the baseline is re-anchored afterwards, so no byte is counted twice
     * or lost. A segment that never carried traffic is dropped instead of being
     * written to history, so empty sessions are not created by transitions or
     * confirmations.
     */
    private fun splitCurrentSession(
        nextPeriodId: String = currentPeriodId,
        startNewSession: Boolean = true
    ) {
        if (!isRunning) return

        // No live segment (e.g. reconnecting after an offline period): start
        // one, but never "finalize" the previous identity a second time.
        if (!sessionActive) {
            if (startNewSession) {
                beginSession(nextPeriodId)
                updateNotification(0L, 0L)
            }
            return
        }

        takeSample()

        if (accumulatedDownload + accumulatedUpload > 0L) {
            finalizeCurrentSession()
        } else {
            clearCheckpoint()
            TrafficMonitoringService.clearAssignedNetworkId(this, sessionUuid)
        }

        if (startNewSession) {
            beginSession(nextPeriodId)
            updateNotification(0L, 0L)
        } else {
            // Disconnected: keep the service alive but stop owning a session.
            resetSessionState()
            updateNotification(0L, 0L)
        }
    }

    /**
     * Forgets every piece of live-session state without touching the pending
     * queue. The service keeps running; the next Wi-Fi connection starts a fresh
     * session with a new period id.
     */
    private fun resetSessionState() {
        sessionActive = false
        sessionUuid = ""
        currentPeriodId = ""
        sessionStartMs = 0L
        accumulatedDownload = 0L
        accumulatedUpload = 0L
        baselineRx = -1L
        baselineTx = -1L
        hasValidBaseline = false
        clearCheckpoint()
    }

    /**
     * Rotates the live session when the device's local date changes.
     *
     * The boundary is derived from the session's own start time, which makes the
     * check self-correcting after a service restart, a delayed tick, or a
     * timezone change — no extra persisted state is needed.
     *
     * `splitCurrentSession()` keeps the current Wi-Fi connection period id and
     * generates a new session UUID, so the two days stay separate sessions of
     * the same connection while traffic is finalized exactly once.
     */
    private fun rotateSessionAtMidnightIfNeeded() {
        if (!isRunning || !sessionActive) return

        val boundaryMs = firstCairoMidnightAfter(sessionStartMs)
        if (System.currentTimeMillis() < boundaryMs) return

        Log.i(
            TAG,
            "Local midnight reached — rotating session in period $currentPeriodId"
        )
        splitCurrentSession() // same period id, new session uuid
    }

    private fun stopMonitoring() {
        handler.removeCallbacks(sampleRunnable)

        if (!isRunning) {
            // A duplicated or stale STOP must not re-sample and finalize an
            // already completed segment: that would append a second, inflated
            // pending entry for the same UUID.
            detachForeground()
            stopSelf()
            return
        }

        if (sessionActive) {
            takeSample()               // capture final delta before stopping
            finalizeCurrentSession()
        }
        resetSessionState()
        isRunning = false

        cancelClassificationNotification(this)
        classificationNotifier.clearNotifiedPeriod()

        // NetworkCallback is unregistered in onDestroy; we don't unregister
        // here so it stays active if the service is restarted by START_STICKY.

        detachForeground()
        stopSelf()
    }

    private fun detachForeground() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    // ── Sampling ────────────────────────────────────────────────────────────

    /**
     * Reads the current TrafficStats counters, computes the delta since the
     * last baseline, handles counter resets (negative delta = reboot), and
     * updates the accumulated totals + live checkpoint.
     */
    private fun takeSample() {
        // Offline (or already finalized): nothing may be attributed to a
        // session, and no checkpoint may be re-created.
        if (!sessionActive) return

        val reading = readWlanTrafficCounter()
        if (reading is TrafficCounterReading.Unavailable) {
            // Never accumulate or anchor a baseline from invalid/unsupported readings.
            // Invalidate the existing baseline so when valid readings resume, a fresh
            // baseline is established before any further delta is accumulated.
            baselineRx = -1L
            baselineTx = -1L
            hasValidBaseline = false
            measurementAvailable = false
            writeCheckpoint()
            updateNotification(accumulatedDownload, accumulatedUpload)
            return
        }

        val available = reading as TrafficCounterReading.Available
        val rx = available.rxBytes
        val tx = available.txBytes
        measurementAvailable = true

        if (!hasValidBaseline || baselineRx < 0L || baselineTx < 0L) {
            // First valid reading (at session start or after unavailability):
            // establish a safe fresh baseline without fabricating a delta.
            baselineRx = rx
            baselineTx = tx
            hasValidBaseline = true
            writeCheckpoint()
            updateNotification(accumulatedDownload, accumulatedUpload)
            return
        }

        val deltaRx = rx - baselineRx
        val deltaTx = tx - baselineTx

        // Handle each direction independently: if only one counter decreases/resets,
        // re-anchor that direction without adding a negative delta while continuing
        // to accumulate the valid delta from the other direction.
        if (deltaRx >= 0L) {
            accumulatedDownload += deltaRx
        }
        baselineRx = rx

        if (deltaTx >= 0L) {
            accumulatedUpload += deltaTx
        }
        baselineTx = tx

        writeCheckpoint()
        updateNotification(accumulatedDownload, accumulatedUpload)
    }

    // ── Checkpoint (live, SharedPreferences) ────────────────────────────────

    private fun writeCheckpoint() {
        if (!isRunning || !sessionActive || sessionUuid.isEmpty()) return
        checkpointStore.write(
            uuid               = sessionUuid,
            networkName        = currentNetworkName,
            startMs            = sessionStartMs,
            accumulatedDownload = accumulatedDownload,
            accumulatedUpload  = accumulatedUpload,
            baselineRx         = baselineRx,
            baselineTx         = baselineTx,
            ssid               = lastKnownSsid,
            periodId           = currentPeriodId,
        )
    }

    private fun clearCheckpoint() = checkpointStore.clear()

    // ── Pending session queue (durable, UUID-keyed) ─────────────────────────

    /**
     * Moves the current completed segment into the persistent pending queue and
     * clears the live checkpoint. Each entry is UUID-keyed to allow idempotent
     * import into Drift on the Flutter side.
     *
     * The confirmed Drift network id (if the user confirmed one for this
     * segment) travels with the entry, so the imported session is classified
     * exactly as the user decided — never guessed by native code.
     */
    private fun finalizeCurrentSession(endMs: Long = System.currentTimeMillis()) {
        if (!sessionActive || sessionUuid.isEmpty()) return

        val safeEndMs = endMs.coerceAtLeast(sessionStartMs)
        val durationSeconds = ((safeEndMs - sessionStartMs) / 1_000L).toInt()
        val assigned = TrafficMonitoringService.resolveAssignedNetworkId(this, sessionUuid)

        val entry = JSONObject().apply {
            put("uuid",            sessionUuid)
            put("networkName",     currentNetworkName)
            put("startTimeMs",     sessionStartMs)
            put("endTimeMs",       safeEndMs)
            put("durationSeconds", durationSeconds)
            put("downloadBytes",   accumulatedDownload)
            put("uploadBytes",     accumulatedUpload)
            put("totalBytes",      accumulatedDownload + accumulatedUpload)
            put("networkId",       assigned ?: JSONObject.NULL)
            put("periodId",        currentPeriodId)
        }

        // Persist queue addition and checkpoint/assignment removal atomically in one commit.
        // Only mark the live segment closed once the durable commit succeeds.
        if (pendingQueue.enqueueAndClearActiveState(entry, sessionUuid)) {
            sessionActive = false
        }
    }

    // ── Notification ─────────────────────────────────────────────────────────

    private fun maybeNotifyClassification(ssid: String?) {
        if (!isRunning || !sessionActive) return
        classificationNotifier.maybeNotify(ssid, currentPeriodId, sessionUuid)
    }

    /**
     * Pushes a lightweight event to Flutter when the app is attached, so the
     * Dashboard can reflect a notification decision immediately.
     */
    private fun broadcastUiAction(payload: Map<String, Any?>) {
        pendingUiAction = JSONObject(payload).toString()
        uiActionListener?.invoke(pendingUiAction ?: "")
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun updateNotification(download: Long, upload: Long) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildNotification(formatStats(download, upload)))
    }

    private fun buildNotification(statusText: String): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentPendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, TrafficMonitoringService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 1, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("NetScope — Wi-Fi Monitoring")
            .setContentText(statusText)
            // TrafficStats measures the whole Wi-Fi interface, never a single
            // SSID — keep that explicit wherever numbers are shown.
            .setSubText("Entire Wi-Fi interface")
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(contentPendingIntent)
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "Stop",
                stopPendingIntent
            )
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                "Wi-Fi Traffic Monitoring",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows active background Wi-Fi traffic monitoring status"
                setShowBadge(false)
            }
            manager.createNotificationChannel(serviceChannel)

            // Default importance: a new Wi-Fi connection is worth a sound/vibration
            // because it needs a decision. It is still dismissible.
            val classificationChannel = NotificationChannel(
                CLASSIFICATION_CHANNEL_ID,
                "Wi-Fi Classification",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Asks which saved network a new Wi-Fi connection belongs to"
                setShowBadge(true)
            }
            manager.createNotificationChannel(classificationChannel)
        }
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    private fun formatStats(download: Long, upload: Long): String {
        if (!measurementAvailable && download == 0L && upload == 0L) {
            return "Measurement unavailable"
        }
        return "↓ ${formatBytes(download)}  ↑ ${formatBytes(upload)}"
    }

    private fun formatBytes(bytes: Long): String {
        return when {
            bytes >= 1_073_741_824L -> "%.1f GB".format(bytes / 1_073_741_824.0)
            bytes >= 1_048_576L     -> "%.1f MB".format(bytes / 1_048_576.0)
            bytes >= 1_024L         -> "%.1f KB".format(bytes / 1_024.0)
            else                    -> "$bytes B"
        }
    }
}
