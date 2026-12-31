package com.dormnet.dormnet_mini

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.app.NotificationCompat

/**
 * يبني إشعارات تصنيف الشبكة ويعرضها، ويتتبع الفترة التي سبق إشعارها
 * لمنع التكرار خلال نفس فترة الاتصال.
 *
 * الكلاس لا يتخذ قرارات تصنيف بنفسه — فقط يعرض الإشعار ويحفظ
 * معرّف الفترة المُشعَر بها في SharedPreferences.
 */
class ClassificationNotifier(private val context: Context) {

    private val prefs
        get() = context.getSharedPreferences(
            TrafficMonitoringService.PREFS_NAME,
            Context.MODE_PRIVATE
        )

    private val manager
        get() = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    /**
     * Shows the classification notification at most once per [periodId].
     * If already shown for this period and the SSID was null at that time,
     * updates the notification text when [ssid] is now available.
     * No-ops when the session is already assigned.
     */
    fun maybeNotify(ssid: String?, periodId: String, sessionUuid: String) {
        if (TrafficMonitoringService.readAssignedNetworkId(context, sessionUuid) != null) return

        val notifiedPeriod = prefs.getString(TrafficMonitoringService.KEY_NOTIFIED_PERIOD, null)

        if (notifiedPeriod == periodId) {
            // إذا أصبح الـ SSID معروفًا بعد الإشعار الأول، حدّث النص فقط دون إعادة ضبط المفتاح
            if (!ssid.isNullOrBlank()) updateSsid(ssid, periodId)
            return
        }

        val saved = TrafficMonitoringService.readSavedNetworks(context)
        val matched = if (!ssid.isNullOrBlank())
            saved.firstOrNull { it.name.equals(ssid, ignoreCase = true) } else null

        manager.notify(
            TrafficMonitoringService.CLASSIFICATION_NOTIFICATION_ID,
            build(context, ssid, matched, saved, periodId)
        )
        prefs.edit().putString(TrafficMonitoringService.KEY_NOTIFIED_PERIOD, periodId).apply()
    }

    /**
     * Re-posts the notification with the now-known SSID without resetting the
     * dedup key — the period is still the same connection.
     */
    fun updateSsid(ssid: String, periodId: String) {
        if (ssid.isBlank()) return
        val saved = TrafficMonitoringService.readSavedNetworks(context)
        val matched = saved.firstOrNull { it.name.equals(ssid, ignoreCase = true) }
        manager.notify(
            TrafficMonitoringService.CLASSIFICATION_NOTIFICATION_ID,
            build(context, ssid, matched, saved, periodId)
        )
    }

    /** Clears the dedup key so the next connection period can notify again. */
    fun clearNotifiedPeriod() {
        prefs.edit().remove(TrafficMonitoringService.KEY_NOTIFIED_PERIOD).apply()
    }

    companion object {

        private fun build(
            context: Context,
            ssid: String?,
            matched: SavedNetwork?,
            saved: List<SavedNetwork>,
            periodId: String,
        ): android.app.Notification {
            val title = when {
                ssid.isNullOrBlank() -> "New Wi-Fi connection"
                matched != null      -> "Confirm Wi-Fi: $ssid"
                else                 -> "New Wi-Fi: $ssid"
            }
            val text = when {
                ssid.isNullOrBlank() -> "New Wi-Fi detected. Tap to assign it to a network."
                matched != null      -> "Saved network \"${matched.name}\". Assign this connection?"
                else                 -> "New Wi-Fi network detected. Choose a network to assign this traffic."
            }

            val builder = NotificationCompat.Builder(
                context,
                TrafficMonitoringService.CLASSIFICATION_CHANNEL_ID
            )
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setSmallIcon(android.R.drawable.stat_notify_sync)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(openAppIntent(context, ssid, periodId))

            builder.addAction(android.R.drawable.ic_menu_add, "Add new",
                addNetworkIntent(context, ssid, periodId))
            builder.addAction(android.R.drawable.ic_menu_save, "Choose network",
                chooseNetworkIntent(context, ssid, periodId))

            return builder.build()
        }

        /**
         * PendingIntent identity is based on action+data URI, not extras.
         * Each button uses a distinct URI so they don't collapse to the same intent.
         */
        private fun chooseNetworkIntent(context: Context, ssid: String?, periodId: String): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = TrafficMonitoringService.ACTION_CHOOSE_NETWORK
                data   = Uri.parse("dormnet://classify/choose")
                flags  = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(TrafficMonitoringService.EXTRA_SSID, ssid)
                putExtra(TrafficMonitoringService.EXTRA_PERIOD_ID, periodId)
            }
            return PendingIntent.getActivity(context, 2_003, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }

        private fun addNetworkIntent(context: Context, ssid: String?, periodId: String): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = TrafficMonitoringService.ACTION_OPEN_ADD_NETWORK
                data   = Uri.parse("dormnet://classify/add")
                flags  = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(TrafficMonitoringService.EXTRA_SSID, ssid)
                putExtra(TrafficMonitoringService.EXTRA_PERIOD_ID, periodId)
            }
            return PendingIntent.getActivity(context, 2_001, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }

        private fun openAppIntent(context: Context, ssid: String?, periodId: String): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = TrafficMonitoringService.ACTION_OPEN_ADD_NETWORK
                data   = Uri.parse("dormnet://classify/open")
                flags  = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(TrafficMonitoringService.EXTRA_SSID, ssid)
                putExtra(TrafficMonitoringService.EXTRA_PERIOD_ID, periodId)
            }
            return PendingIntent.getActivity(context, 2_002, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
    }
}
