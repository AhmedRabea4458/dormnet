package com.dormnet.dormnet_mini

import android.content.Context
import android.os.SystemClock
import org.json.JSONObject

/**
 * يحفظ نقطة تفتيش الجلسة الحية في SharedPreferences حتى تبقى
 * البيانات آمنة عند موت العملية بين عينات TrafficStats.
 */
class SessionCheckpointStore(private val context: Context) {

    private val prefs
        get() = context.getSharedPreferences(
            TrafficMonitoringService.PREFS_NAME,
            Context.MODE_PRIVATE
        )

    /**
     * Persists the current in-progress session state together with monotonic
     * boot continuity evidence ([bootCount] and [checkpointElapsedRealtimeMs]).
     * Called after every sample and after assignment changes.
     */
    fun write(
        uuid: String,
        networkName: String,
        startMs: Long,
        accumulatedDownload: Long,
        accumulatedUpload: Long,
        baselineRx: Long,
        baselineTx: Long,
        ssid: String?,
        periodId: String,
    ) {
        val existing = readJson()?.takeIf { it.optString("uuid") == uuid }
        val assigned = TrafficMonitoringService.resolveAssignedNetworkId(
            context = context,
            uuid = uuid,
            checkpoint = existing,
        )
        val nowMs = System.currentTimeMillis()
        val elapsedMs = SystemClock.elapsedRealtime()
        val bootCount = TrafficMonitoringService.readBootCount(context)

        val cp = JSONObject().apply {
            put("uuid",                        uuid)
            put("networkName",                 networkName)
            put("startTimeMs",                 startMs)
            put("lastCheckpointMs",            nowMs)
            put("checkpointElapsedRealtimeMs", elapsedMs)
            put("bootCount",                   bootCount)
            put("accumulatedDownload",         accumulatedDownload)
            put("accumulatedUpload",           accumulatedUpload)
            put("baselineRx",                  baselineRx)
            put("baselineTx",                  baselineTx)
            put("networkId",                   assigned ?: JSONObject.NULL)
            put("ssid",                        ssid ?: JSONObject.NULL)
            put("periodId",                    periodId)
        }
        prefs.edit().putString(TrafficMonitoringService.KEY_CHECKPOINT, cp.toString()).apply()
    }

    /** Removes the checkpoint synchronously. */
    fun clear(): Boolean =
        prefs.edit().remove(TrafficMonitoringService.KEY_CHECKPOINT).commit()

    /**
     * Reads the raw checkpoint JSON for the [getActiveSession] MethodChannel call.
     * Returns null when no checkpoint is stored.
     */
    fun readRaw(): String? =
        prefs.getString(TrafficMonitoringService.KEY_CHECKPOINT, null)

    /** Parses the stored checkpoint JSON, or returns null if absent or malformed. */
    fun readJson(): JSONObject? {
        val raw = readRaw() ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }
}
