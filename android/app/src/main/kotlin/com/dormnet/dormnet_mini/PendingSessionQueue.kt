package com.dormnet.dormnet_mini

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * طابور الجلسات المكتملة في انتظار الاستيراد إلى Drift.
 *
 * كل إدخال هو JSONObject يحمل uuid فريد. الإدخالات مخزّنة في
 * SharedPreferences كـ JSON array، وتُزال فقط بعد أن يؤكد Flutter
 * استيرادها — هذا يضمن عدم ضياع أي بيانات حتى عند موت العملية.
 */
class PendingSessionQueue(private val context: Context) {

    private val prefs
        get() = context.getSharedPreferences(
            TrafficMonitoringService.PREFS_NAME,
            Context.MODE_PRIVATE
        )

    /** Returns the raw JSON string of the queue (for the Flutter MethodChannel). */
    fun readRaw(): String =
        prefs.getString(TrafficMonitoringService.KEY_PENDING_SESSIONS, "[]") ?: "[]"

    /**
     * Appends [entry] to the queue unless its UUID is already present.
     * Uses synchronous [commit] so callers know the entry is durable on disk.
     * Returns true when the entry was newly persisted, false if duplicate or empty UUID.
     */
    fun enqueue(entry: JSONObject): Boolean {
        val uuid = entry.optString("uuid", "")
        if (uuid.isEmpty()) return false

        val rawArr = prefs.getString(TrafficMonitoringService.KEY_PENDING_SESSIONS, "[]")
        val arr = try { JSONArray(rawArr) } catch (_: Exception) { JSONArray() }

        // إدخال مكرر — لا يُضاف مرة ثانية
        for (i in 0 until arr.length()) {
            if (arr.optJSONObject(i)?.optString("uuid", "") == uuid) return false
        }

        arr.put(entry)
        return prefs.edit()
            .putString(TrafficMonitoringService.KEY_PENDING_SESSIONS, arr.toString())
            .commit()
    }

    /**
     * Atomically appends [entry] (deduplicated by UUID) to the durable pending queue
     * AND clears the live checkpoint + matching active assignment in a single
     * synchronous [SharedPreferences.Editor.commit].
     *
     * If the disk commit fails, the live checkpoint is NOT removed so confirmed
     * session bytes remain recoverable on the next attempt.
     */
    fun enqueueAndClearActiveState(entry: JSONObject, sessionUuid: String): Boolean {
        val uuid = entry.optString("uuid", sessionUuid)
        if (uuid.isEmpty()) return false

        val rawArr = prefs.getString(TrafficMonitoringService.KEY_PENDING_SESSIONS, "[]")
        val arr = try { JSONArray(rawArr) } catch (_: Exception) { JSONArray() }

        var alreadyQueued = false
        for (i in 0 until arr.length()) {
            if (arr.optJSONObject(i)?.optString("uuid", "") == uuid) {
                alreadyQueued = true
                break
            }
        }
        if (!alreadyQueued) {
            arr.put(entry)
        }

        val editor = prefs.edit()
            .putString(TrafficMonitoringService.KEY_PENDING_SESSIONS, arr.toString())

        val rawCheckpoint = prefs.getString(TrafficMonitoringService.KEY_CHECKPOINT, null)
        if (rawCheckpoint != null) {
            val cpMatches = try {
                val cpUuid = JSONObject(rawCheckpoint).optString("uuid", "")
                cpUuid.isEmpty() || cpUuid == uuid
            } catch (_: Exception) {
                true
            }
            if (cpMatches) {
                editor.remove(TrafficMonitoringService.KEY_CHECKPOINT)
            }
        }

        val rawAssignment = prefs.getString(TrafficMonitoringService.KEY_ACTIVE_ASSIGNMENT, null)
        if (rawAssignment != null) {
            val assignMatches = try {
                val assignUuid = JSONObject(rawAssignment).optString("uuid", "")
                assignUuid.isEmpty() || assignUuid == uuid
            } catch (_: Exception) {
                true
            }
            if (assignMatches) {
                editor.remove(TrafficMonitoringService.KEY_ACTIVE_ASSIGNMENT)
            }
        }

        return editor.commit()
    }

    /** Clears the entire queue synchronously. */
    fun clear() {
        prefs.edit().remove(TrafficMonitoringService.KEY_PENDING_SESSIONS).commit()
    }

    /**
     * Removes entries whose UUID is in [uuids], leaving any entries appended
     * by the native service after Flutter read the queue untouched.
     * Returns the number of entries removed (0 if commit fails).
     */
    fun remove(uuids: Set<String>): Int {
        if (uuids.isEmpty()) return 0

        val rawArr = prefs.getString(TrafficMonitoringService.KEY_PENDING_SESSIONS, "[]")
        val source = try { JSONArray(rawArr) } catch (_: Exception) { JSONArray() }
        val remaining = JSONArray()
        var removed = 0

        for (i in 0 until source.length()) {
            val item = source.optJSONObject(i) ?: continue
            if (uuids.contains(item.optString("uuid", ""))) removed++
            else remaining.put(item)
        }

        if (removed == 0) return 0
        val committed = prefs.edit()
            .putString(TrafficMonitoringService.KEY_PENDING_SESSIONS, remaining.toString())
            .commit()
        return if (committed) removed else 0
    }
}
