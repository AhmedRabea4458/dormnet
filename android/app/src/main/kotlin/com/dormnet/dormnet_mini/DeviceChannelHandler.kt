package com.dormnet.dormnet_mini

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class DeviceChannelHandler(
    private val activity: Activity,
    private val messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null

    // تبقى النية محفوظة إلى أن يستهلكها Flutter عبر consumeUiAction.
    private var pendingIntentAction: String? = null

    private val wifiStateReader = WifiStateReader(activity)

    fun attach() {
        val ch = MethodChannel(messenger, CHANNEL)
        channel = ch
        TrafficMonitoringService.setUiActionListener { payload -> deliverAction(payload) }
        ch.setMethodCallHandler(this)
    }

    fun detach() {
        TrafficMonitoringService.setUiActionListener(null)
        channel?.setMethodCallHandler(null)
        channel = null
    }

    fun handleOpenIntent(intent: Intent?) {
        val action = intent?.action ?: return

        val payload = when (action) {
            TrafficMonitoringService.ACTION_OPEN_ADD_NETWORK -> {
                JSONObject().apply {
                    put("type", "open_add_network")
                    put("ssid", intent.getStringExtra(TrafficMonitoringService.EXTRA_SSID))
                    put("periodId", intent.getStringExtra(TrafficMonitoringService.EXTRA_PERIOD_ID))
                }.toString()
            }
            TrafficMonitoringService.ACTION_CHOOSE_NETWORK -> {
                JSONObject().apply {
                    put("type", "open_choose_network")
                    put("ssid", intent.getStringExtra(TrafficMonitoringService.EXTRA_SSID))
                    put("periodId", intent.getStringExtra(TrafficMonitoringService.EXTRA_PERIOD_ID))
                }.toString()
            }
            else -> return
        }

        TrafficMonitoringService.cancelClassificationNotification(activity)
        pendingIntentAction = payload
        deliverAction(payload)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPlatformVersion" -> {
                result.success("Android ${Build.VERSION.RELEASE}")
            }
            "getWifiTraffic" -> {
                result.success(getWifiTraffic())
            }

            "ensurePermissions" -> {
                try {
                    result.success(ensurePermissions())
                } catch (e: Exception) {
                    result.error("PERMISSION_REQUEST_FAILED", e.message, null)
                }
            }

            "setSavedNetworks" -> {
                try {
                    val json = call.argument<String>("networks") ?: "[]"
                    TrafficMonitoringService.writeSavedNetworks(activity, json)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SAVED_NETWORKS_FAILED", e.message, null)
                }
            }

            "cancelClassificationNotification" -> {
                try {
                    TrafficMonitoringService.cancelClassificationNotification(activity)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("NOTIFICATION_CANCEL_FAILED", e.message, null)
                }
            }

            "showDailyUsageAlert" -> {
                try {
                    val notificationId = call.argument<Int>("notificationId")
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    if (notificationId == null || title.isNullOrBlank() || body.isNullOrBlank()) {
                        result.success(mapOf("delivered" to false, "reason" to "invalid_payload"))
                        return@onMethodCall
                    }
                    val outcome = DailyUsageAlertNotifier.showAlert(
                        context = activity,
                        notificationId = notificationId,
                        title = title,
                        body = body,
                    )
                    result.success(
                        mapOf(
                            "delivered" to outcome.delivered,
                            "reason" to outcome.reason,
                        )
                    )
                } catch (e: Exception) {
                    result.success(mapOf("delivered" to false, "reason" to "delivery_failed"))
                }
            }

            "getAlertNotificationStatus" -> {
                try {
                    val status = DailyUsageAlertNotifier.canPostNotifications(activity)
                    result.success(
                        mapOf(
                            "enabled" to status.delivered,
                            "reason" to status.reason,
                        )
                    )
                } catch (_: Exception) {
                    result.success(mapOf("enabled" to false, "reason" to "unknown"))
                }
            }

            "openNotificationSettings" -> {
                try {
                    result.success(DailyUsageAlertNotifier.openNotificationSettings(activity))
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "consumeUiAction" -> {
                try {
                    val fromIntent = pendingIntentAction
                    pendingIntentAction = null
                    result.success(
                        fromIntent ?: TrafficMonitoringService.consumeUiAction()
                    )
                } catch (e: Exception) {
                    result.error("UI_ACTION_FAILED", e.message, null)
                }
            }

            "startMonitoringService" -> {
                try {
                    val networkName = call.argument<String>("networkName") ?: "Wi-Fi"
                    val serviceIntent = Intent(activity, TrafficMonitoringService::class.java).apply {
                        action = TrafficMonitoringService.ACTION_START
                        putExtra(TrafficMonitoringService.EXTRA_NETWORK_NAME, networkName)
                    }

                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        activity.startForegroundService(serviceIntent)
                    } else {
                        activity.startService(serviceIntent)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SERVICE_START_FAILED", e.message, null)
                }
            }

            "stopMonitoringService" -> {
                // الإنهاء المتزامن يضمن اكتمال الجلسة قبل استيراد Flutter.
                try {
                    val stopped = TrafficMonitoringService.instance?.stopMonitoringNow() == true

                    if (!stopped && TrafficMonitoringService.isRunning) {
                        val serviceIntent =
                            Intent(activity, TrafficMonitoringService::class.java).apply {
                                action = TrafficMonitoringService.ACTION_STOP
                            }
                        activity.startService(serviceIntent)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SERVICE_STOP_FAILED", e.message, null)
                }
            }

            "splitActiveSession" -> {
                try {
                    val split = TrafficMonitoringService.instance?.splitSessionNow() == true
                    result.success(split)
                } catch (e: Exception) {
                    result.error("SESSION_SPLIT_FAILED", e.message, null)
                }
            }

            "assignSessionNetwork" -> {
                // نخزّن معرّف Drift فقط؛ التصنيف لا يحدث تلقائيًا ولا يُقبل لمعرّف جلسة قديم.
                try {
                    val uuid = call.argument<String>("sessionUuid")
                    if (uuid.isNullOrBlank()) {
                        result.error("INVALID_SESSION", "sessionUuid is required", null)
                        return@onMethodCall
                    }
                    val networkId = call.argument<Int>("networkId")
                    val applied = TrafficMonitoringService.assignActiveSessionNetwork(
                        activity,
                        uuid,
                        networkId,
                    )
                    if (applied) {
                        TrafficMonitoringService.cancelClassificationNotification(activity)
                        TrafficMonitoringService.instance?.refreshCheckpointNow()
                    }
                    result.success(applied)
                } catch (e: Exception) {
                    result.error("ASSIGNMENT_FAILED", e.message, null)
                }
            }

            "getActiveSession" -> {
                // دمج التعيين المعتمد عبر نفس مسار الاسترداد الموحّد قبل إرسال الحالة إلى Flutter
                try {
                    if (!TrafficMonitoringService.isRunning) {
                        result.success(null)
                        return@onMethodCall
                    }
                    val raw = SessionCheckpointStore(activity).readRaw()
                    if (raw == null) {
                        result.success(null)
                        return@onMethodCall
                    }

                    val obj = org.json.JSONObject(raw)
                    val uuid = obj.optString("uuid", "")
                    val assigned = TrafficMonitoringService.resolveAssignedNetworkId(
                        context = activity,
                        uuid = uuid,
                        checkpoint = obj,
                    )
                    obj.put("networkId", assigned ?: org.json.JSONObject.NULL)

                    result.success(obj.toString())
                } catch (e: Exception) {
                    result.error("CHECKPOINT_READ_FAILED", e.message, null)
                }
            }

            "recoverStaleSession" -> {
                try {
                    result.success(TrafficMonitoringService.recoverStaleCheckpoint(activity))
                } catch (e: Exception) {
                    result.error("RECOVERY_FAILED", e.message, null)
                }
            }

            "removePendingSessions" -> {
                try {
                    val uuids = call.argument<List<String>>("uuids") ?: emptyList()
                    val removed = PendingSessionQueue(activity).remove(uuids.toSet())
                    result.success(removed)
                } catch (e: Exception) {
                    result.error("PENDING_REMOVE_FAILED", e.message, null)
                }
            }

            "isMonitoringServiceRunning" -> {
                result.success(TrafficMonitoringService.isRunning)
            }

            "getPendingSessions" -> {
                try {
                    result.success(PendingSessionQueue(activity).readRaw())
                } catch (e: Exception) {
                    result.error("PREFS_READ_FAILED", e.message, null)
                }
            }

            "clearPendingSessions" -> {
                try {
                    PendingSessionQueue(activity).clear()
                    result.success(true)
                } catch (e: Exception) {
                    result.error("PREFS_CLEAR_FAILED", e.message, null)
                }
            }
            "getWifiState" -> {
                try {
                    result.success(wifiStateReader.read())
                } catch (e: Exception) {
                    result.error("WIFI_STATE_READ_FAILED", e.message, null)
                }
            }

            "getWifiInfo" -> {
                try {
                    result.success(wifiStateReader.readInfo())
                } catch (e: SecurityException) {
                    result.error("WIFI_PERMISSION", "Wi-Fi permission is required", null)
                } catch (e: Exception) {
                    result.error("WIFI_ERROR", e.message, null)
                }
            }

            "getThemeMode" -> {
                try {
                    val prefs = activity.getSharedPreferences(
                        TrafficMonitoringService.PREFS_NAME,
                        Context.MODE_PRIVATE,
                    )
                    val stored = prefs.getString(KEY_THEME_MODE, "system")
                    result.success(if (stored in VALID_THEME_MODES) stored else "system")
                } catch (_: Exception) {
                    result.success("system")
                }
            }

            "setThemeMode" -> {
                try {
                    val mode = call.argument<String>("mode")?.trim()?.lowercase()
                    if (mode == null || mode !in VALID_THEME_MODES) {
                        result.error(
                            "INVALID_THEME_MODE",
                            "mode must be one of: system, light, dark",
                            null,
                        )
                        return@onMethodCall
                    }
                    val committed = activity
                        .getSharedPreferences(
                            TrafficMonitoringService.PREFS_NAME,
                            Context.MODE_PRIVATE,
                        )
                        .edit()
                        .putString(KEY_THEME_MODE, mode)
                        .commit()
                    result.success(committed)
                } catch (e: Exception) {
                    result.error("THEME_PREF_WRITE_FAILED", e.message, null)
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun deliverAction(payload: String) {
        val ch = channel
        if (ch == null) {
            pendingIntentAction = payload
        } else {
            ch.invokeMethod("uiAction", payload)
        }
    }

    private fun getWifiTraffic(): Map<String, Any> {
        return when (val reading = TrafficMonitoringService.readWlanTrafficCounter()) {
            is TrafficMonitoringService.Companion.TrafficCounterReading.Available -> mapOf(
                "downloadBytes" to reading.rxBytes,
                "uploadBytes" to reading.txBytes,
                "available" to true,
            )
            is TrafficMonitoringService.Companion.TrafficCounterReading.Unavailable -> mapOf(
                "downloadBytes" to 0L,
                "uploadBytes" to 0L,
                "available" to false,
                "unavailableReason" to reading.reason,
            )
        }
    }

    private fun ensurePermissions(): Boolean {
        val missing = ArrayList<String>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        if (activity.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.ACCESS_FINE_LOCATION)
        }

        if (missing.isEmpty()) return true

        ActivityCompat.requestPermissions(activity, missing.toTypedArray(), REQUEST_PERMISSIONS)
        return false
    }

    companion object {
        private const val CHANNEL = "com.dormnet/device"
        private const val REQUEST_PERMISSIONS = 4711
        private const val KEY_THEME_MODE = "app_theme_mode"
        private val VALID_THEME_MODES = setOf("system", "light", "dark")
    }
}
