package com.dormnet.dormnet_mini

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiInfo
import org.json.JSONObject

internal class WifiStateReader(private val context: Context) {

    fun read(): Map<String, Any?> {
        // الخدمة هي المرجع أثناء التشغيل؛ وعند توقفها نقرأ الحالة الحية لأن المخزنة قد تكون قديمة.
        if (TrafficMonitoringService.isRunning) {
            val prefs = context.getSharedPreferences(
                TrafficMonitoringService.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val raw = prefs.getString(TrafficMonitoringService.KEY_WIFI_STATE, null)
            if (raw == null) {
                return mapOf("connected" to false, "ssid" to null)
            }

            return try {
                val obj = JSONObject(raw)
                val ssid = if (obj.isNull("ssid")) null else obj.getString("ssid")
                mapOf(
                    "connected" to obj.getBoolean("connected"),
                    "ssid" to ssid
                )
            } catch (_: Exception) {
                mapOf("connected" to false, "ssid" to null)
            }
        }

        val (connected, ssid) = readLive()
        return mapOf("connected" to connected, "ssid" to ssid)
    }

    fun readInfo(): Map<String, Any?> {
        val (connected, ssid) = readLive()
        return mapOf(
            "connected" to connected,
            "ssid" to when {
                !connected -> "Not connected"
                ssid == null -> "Unknown"
                else -> ssid
            }
        )
    }

    private fun readLive(): Pair<Boolean, String?> {
        val manager =
            context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val capabilities = manager.getNetworkCapabilities(manager.activeNetwork)
        val connected =
            capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true

        val ssid = if (connected) {
            (capabilities?.transportInfo as? WifiInfo)?.ssid
                ?.removeSurrounding("\"")
                ?.takeUnless {
                    it.isBlank() || it.equals("<unknown ssid>", ignoreCase = true)
                }
        } else {
            null
        }

        return connected to ssid
    }
}
