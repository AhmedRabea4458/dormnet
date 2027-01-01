package com.dormnet.dormnet_mini

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat

/**
 * Displays local Daily Usage Alert notifications on a dedicated Android channel
 * (`daily_usage_alerts`).
 *
 * - Never creates custom audio playback; uses default system notification sound
 *   and vibration while respecting user channel settings and DND.
 * - Never overwrites an existing channel whose preferences the user may have customized.
 * - Never reports delivery success when POST_NOTIFICATIONS is denied, system
 *   notifications are disabled, or NotificationManager throws.
 */
object DailyUsageAlertNotifier {

    const val CHANNEL_ID = "daily_usage_alerts"
    const val CHANNEL_NAME = "Daily Usage Alerts"
    const val CHANNEL_DESCRIPTION = "Alerts when daily Wi-Fi usage crosses configured thresholds"
    const val KEY_NOTIFICATION_PERMISSION_REQUESTED = "notification_permission_requested"

    data class DeliveryResult(
        val delivered: Boolean,
        val reason: String? = null,
    )

    /** Ensures the `daily_usage_alerts` channel exists without overwriting user settings. */
    @JvmStatic
    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val audioAttributes = AudioAttributes.Builder()
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .build()

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = CHANNEL_DESCRIPTION
            enableVibration(true)
            setSound(Settings.System.DEFAULT_NOTIFICATION_URI, audioAttributes)
            setShowBadge(true)
        }
        manager.createNotificationChannel(channel)
    }

    /**
     * Checks whether notifications are currently permitted for the app without
     * prompting the user.
     */
    @JvmStatic
    fun canPostNotifications(context: Context): DeliveryResult {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return DeliveryResult(delivered = false, reason = "permission_denied")
        }

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !manager.areNotificationsEnabled()) {
            return DeliveryResult(delivered = false, reason = "notifications_disabled")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = manager.getNotificationChannel(CHANNEL_ID)
            if (channel != null && channel.importance == NotificationManager.IMPORTANCE_NONE) {
                return DeliveryResult(delivered = false, reason = "channel_disabled")
            }
        }

        return DeliveryResult(delivered = true, reason = "allowed")
    }

    /**
     * Inspects detailed notification readiness on [activity] without prompting.
     *
     * Distinguishes `not_requested`, `denied`, `permanently_denied`,
     * `notifications_disabled`, `channel_disabled`, and `allowed` wherever
     * Android exposes enough signal.
     */
    @JvmStatic
    fun inspectNotificationReadiness(activity: Activity): DeliveryResult {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            val prefs = activity.getSharedPreferences(
                TrafficMonitoringService.PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val wasRequested = prefs.getBoolean(KEY_NOTIFICATION_PERMISSION_REQUESTED, false)
            val shouldShowRationale = ActivityCompat.shouldShowRequestPermissionRationale(
                activity,
                Manifest.permission.POST_NOTIFICATIONS,
            )
            val reason = when {
                shouldShowRationale -> "denied"
                !wasRequested -> "not_requested"
                else -> "permanently_denied"
            }
            return DeliveryResult(delivered = false, reason = reason)
        }

        val manager = activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !manager.areNotificationsEnabled()) {
            return DeliveryResult(delivered = false, reason = "notifications_disabled")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ensureChannel(activity)
            val channel = manager.getNotificationChannel(CHANNEL_ID)
            if (channel != null && channel.importance == NotificationManager.IMPORTANCE_NONE) {
                return DeliveryResult(delivered = false, reason = "channel_disabled")
            }
        }

        return DeliveryResult(delivered = true, reason = "allowed")
    }

    @JvmStatic
    fun markNotificationPermissionRequested(context: Context) {
        context.getSharedPreferences(
            TrafficMonitoringService.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().putBoolean(KEY_NOTIFICATION_PERMISSION_REQUESTED, true).apply()
    }

    /**
     * Opens the system notification settings screen (or the specific
     * `daily_usage_alerts` channel settings when [openChannelSettings] is true)
     * for this app.
     */
    @JvmStatic
    fun openNotificationSettings(
        context: Context,
        openChannelSettings: Boolean = false,
    ): Boolean {
        if (openChannelSettings && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ensureChannel(context)
            try {
                val channelIntent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                    putExtra(Settings.EXTRA_CHANNEL_ID, CHANNEL_ID)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(channelIntent)
                return true
            } catch (_: Exception) {
                // Fall back to app-level notification settings on OEMs that reject channel intents.
            }
        }

        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", context.packageName, null)
                }
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Posts a single threshold alert notification using a stable [notificationId].
     */
    @JvmStatic
    fun showAlert(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
    ): DeliveryResult {
        val permitted = canPostNotifications(context)
        if (!permitted.delivered) return permitted

        return try {
            ensureChannel(context)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = manager.getNotificationChannel(CHANNEL_ID)
                if (channel != null && channel.importance == NotificationManager.IMPORTANCE_NONE) {
                    return DeliveryResult(delivered = false, reason = "channel_disabled")
                }
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val contentIntent = if (launchIntent != null) {
                PendingIntent.getActivity(
                    context,
                    notificationId,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            } else {
                null
            }

            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_notify_sync)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setDefaults(NotificationCompat.DEFAULT_SOUND or NotificationCompat.DEFAULT_VIBRATE)
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)

            if (contentIntent != null) {
                builder.setContentIntent(contentIntent)
            }

            manager.notify(notificationId, builder.build())
            DeliveryResult(delivered = true)
        } catch (e: SecurityException) {
            DeliveryResult(delivered = false, reason = "permission_denied")
        } catch (e: Exception) {
            DeliveryResult(delivered = false, reason = "delivery_failed")
        }
    }
}
