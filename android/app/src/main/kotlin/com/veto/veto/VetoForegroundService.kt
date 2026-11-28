package com.veto.veto

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageStatsManager
import android.app.usage.UsageEvents
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import java.util.Calendar

class VetoForegroundService : Service() {

    companion object {
        private const val TAG = "VetoForegroundService"
        private const val CHANNEL_ID = "veto_foreground_channel"
        private const val NOTIFICATION_ID = 8888
        private const val POLL_INTERVAL_MS = 2000L // Poll every 2 seconds for responsiveness
        private const val ALERT_CHANNEL_ID = "veto_protection_alerts"
        private const val PROTECTION_NOTIFICATION_ID = 8890
        private const val BEDTIME_NOTIFICATION_ID = 8891
    }

    private val handler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var currentBlockedPackage: String? = null
    private var isPollerRunning = false

    private val checkLimitsRunnable = object : Runnable {
        override fun run() {
            if (isPollerRunning) {
                checkAppLimits()
                handler.postDelayed(this, POLL_INTERVAL_MS)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                buildNotification(),
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, buildNotification())
        }
        
        if (!isPollerRunning) {
            isPollerRunning = true
            handler.post(checkLimitsRunnable)
            Log.d(TAG, "Foreground service started, poller initiated")
        }

        return START_STICKY
    }

    override fun onDestroy() {
        isPollerRunning = false
        handler.removeCallbacks(checkLimitsRunnable)
        removeOverlay()
        Log.d(TAG, "Foreground service stopped")
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Veto Enforcements"
            val descriptionText = "Monitors daily application limits and schedules"
            val importance = NotificationManager.IMPORTANCE_LOW
            val channel = NotificationChannel(CHANNEL_ID, name, importance).apply {
                description = descriptionText
                setShowBadge(false)
            }
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Veto Directives Active")
            .setContentText("Foreground limits and website blocking are enforced.")
            .setSmallIcon(R.drawable.ic_stat_veto)
            .setColor(VetoStyle.VETO)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setOngoing(true)
            .build()
    }

    private val rulesEngine by lazy { VetoRulesEngine(this) }
    private var protectionAlertShown = false
    private var bedtimeWasActive = false

    private fun checkAppLimits() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val masterEnabled = prefs.getBoolean("flutter.veto_system_directives_enabled", true)

        val bedtimeActive = VetoBedtime.isActiveNow(this)
        syncBedtime(bedtimeActive)

        // A lockdown (or bedtime) is running but Android switched the accessibility
        // service off (force-stop, or the user turned it off). Warn loudly, and keep
        // blocking with this service's own overlay as a fallback.
        val lockdown = rulesEngine.isLockdownActive()
        val guardDown = lockdown && !isAccessibilityServiceOn()
        syncProtectionAlert(guardDown)

        val foregroundPackage = getForegroundPackage() ?: return
        if (foregroundPackage == packageName || isLauncher(foregroundPackage)) {
            // Never block Veto itself or the home screen
            removeOverlay()
            return
        }

        if (guardDown && rulesEngine.getActiveRules()[foregroundPackage]?.contains(VetoRulesEngine.WILDCARD) == true) {
            if (overlayView == null || currentBlockedPackage != foregroundPackage) {
                val until = if (rulesEngine.isManualLockdownActive()) lockdownEndLabel() else VetoBedtime.endLabel(this)
                showOverlay(
                    kicker = if (bedtimeActive && !rulesEngine.isManualLockdownActive()) "Bedtime" else "Lockdown active",
                    title = appLabel(foregroundPackage),
                    message = if (until.isNotEmpty()) "This app is vetoed until $until." else "This app is vetoed for now.",
                    targetPackage = foregroundPackage,
                )
            }
            return
        }

        if (!masterEnabled) {
            removeOverlay()
            return
        }

        val limits = getAppLimits()
        val limitRule = limits.firstOrNull { it.packageName == foregroundPackage && it.isActive }

        if (limitRule != null) {
            val usageMinutes = getAppUsageMinutesToday(foregroundPackage)
            Log.d(TAG, "App: ${limitRule.appName}, Usage: ${usageMinutes}m, Limit: ${limitRule.limitMinutes}m")
            if (usageMinutes >= limitRule.limitMinutes) {
                // Re-show whenever the limit is exceeded so it can't just be dismissed
                if (overlayView == null || currentBlockedPackage != foregroundPackage) {
                    showOverlay(
                        kicker = "Daily limit reached",
                        title = limitRule.appName,
                        message = "Your ${limitRule.limitMinutes}-minute allowance is spent.\nIt resets at midnight.",
                        targetPackage = foregroundPackage,
                    )
                }
            } else if (currentBlockedPackage == foregroundPackage) {
                removeOverlay()
            }
        } else if (currentBlockedPackage != null && foregroundPackage != currentBlockedPackage) {
            // No rule for this app — remove an overlay left from a different app
            removeOverlay()
        }
    }

    private fun isAccessibilityServiceOn(): Boolean {
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
        return enabled.split(':').any { it.startsWith("$packageName/") }
    }

    private fun isLauncher(pkg: String): Boolean {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = packageManager.resolveActivity(home, 0)?.activityInfo?.packageName
        return pkg == resolved
    }

    private fun appLabel(pkg: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    } catch (_: Exception) {
        pkg
    }

    private fun lockdownEndLabel(): String {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val end = try { prefs.getLong("flutter.lockdown_end_time", 0L) } catch (_: ClassCastException) { 0L }
        if (end <= 0L) return ""
        return android.text.format.DateFormat.getTimeFormat(this).format(java.util.Date(end))
    }

    /** Posts (once) or clears the "blocking is off" alert. */
    private fun syncProtectionAlert(guardDown: Boolean) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!guardDown) {
            if (protectionAlertShown) nm.cancel(PROTECTION_NOTIFICATION_ID)
            protectionAlertShown = false
            return
        }
        if (protectionAlertShown) return
        protectionAlertShown = true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(ALERT_CHANNEL_ID, "Veto protection alerts", NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "Tells you when Veto can no longer block apps"
                }
            )
        }
        val fix = android.app.PendingIntent.getActivity(
            this, 4242,
            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            android.app.PendingIntent.FLAG_IMMUTABLE
        )
        val n = NotificationCompat.Builder(this, ALERT_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_veto)
            .setColor(VetoStyle.VETO)
            .setContentTitle("Veto's blocking is switched off")
            .setContentText("Your lockdown is still on. Tap to turn Veto back on in Accessibility.")
            .setStyle(NotificationCompat.BigTextStyle().bigText(
                "Your lockdown is still running, but Android switched off Veto's accessibility service " +
                    "(this happens after a force-stop). Blocked apps are covered by the backup block screen " +
                    "for now. Tap to turn Veto back on in Accessibility settings."
            ))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setContentIntent(fix)
            .setOngoing(true)
            .build()
        nm.notify(PROTECTION_NOTIFICATION_ID, n)
    }

    /** Bedtime start/end: announce it once, and switch DND if the user asked for it. */
    private fun syncBedtime(active: Boolean) {
        if (active == bedtimeWasActive) return
        bedtimeWasActive = active
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val settings = VetoBedtime.settings(this)
        val rules = getSharedPreferences("veto_rules", Context.MODE_PRIVATE)
        if (settings?.enableDnd == true && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            nm.isNotificationPolicyAccessGranted
        ) {
            if (active) {
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                rules.edit().putBoolean("dnd_set_by_bedtime", true).apply()
            } else if (rules.getBoolean("dnd_set_by_bedtime", false)) {
                // Only undo DND that Veto itself switched on
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                rules.edit().putBoolean("dnd_set_by_bedtime", false).apply()
            }
        }
        if (active) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                nm.createNotificationChannel(
                    NotificationChannel(ALERT_CHANNEL_ID, "Veto protection alerts", NotificationManager.IMPORTANCE_HIGH)
                )
            }
            nm.notify(
                BEDTIME_NOTIFICATION_ID,
                NotificationCompat.Builder(this, ALERT_CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_stat_veto)
                    .setColor(VetoStyle.VETO)
                    .setContentTitle("Bedtime has started")
                    .setContentText("Your blocked apps stay locked until ${VetoBedtime.endLabel(this)}. Sleep well.")
                    .setAutoCancel(true)
                    .build()
            )
        } else {
            nm.cancel(BEDTIME_NOTIFICATION_ID)
        }
    }

    private var lastEventQueryTs = 0L
    private var trackedForeground: String? = null

    /**
     * Current foreground package, tracked incrementally from UsageEvents.
     * Only new events since the previous poll are read, and the last known app
     * is remembered — so staying in one screen for a long time (no new events)
     * no longer makes the app "disappear" and escape its limit.
     */
    private fun getForegroundPackage(): String? {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val from = if (lastEventQueryTs == 0L) now - 6 * 60 * 60 * 1000L else lastEventQueryTs
        val events = usm.queryEvents(from, now)
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> trackedForeground = event.packageName
                UsageEvents.Event.MOVE_TO_BACKGROUND ->
                    if (event.packageName == trackedForeground) trackedForeground = null
            }
        }
        lastEventQueryTs = now
        return trackedForeground
    }

    /**
     * Get accurate per-app usage minutes today using UsageEvents.
     * 
     * Uses event-level tracking instead of aggregated stats for real-time accuracy.
     * Tracks MOVE_TO_FOREGROUND and MOVE_TO_BACKGROUND events to calculate
     * precise foreground time including the current active session.
     */
    private fun getAppUsageMinutesToday(targetPackage: String): Long {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startTime = calendar.timeInMillis
        val endTime = System.currentTimeMillis()
        
        // Use queryEvents for accurate real-time usage calculation
        val events = usm.queryEvents(startTime, endTime)
        val event = UsageEvents.Event()
        var totalForegroundMs = 0L
        var lastForegroundTimestamp = 0L
        
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.packageName != targetPackage) continue
            
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    lastForegroundTimestamp = event.timeStamp
                }
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    if (lastForegroundTimestamp > 0) {
                        totalForegroundMs += event.timeStamp - lastForegroundTimestamp
                        lastForegroundTimestamp = 0
                    }
                }
            }
        }
        
        // If app is currently in foreground (no background event yet), add time until now
        if (lastForegroundTimestamp > 0) {
            totalForegroundMs += endTime - lastForegroundTimestamp
        }
        
        return totalForegroundMs / (1000 * 60)
    }

    // All callers (the poller, click listeners, onDestroy) run on the main looper,
    // so overlay add/remove happen synchronously. (Previously removal was posted,
    // which ran *after* the new overlay was added and immediately removed it.)
    private fun showOverlay(kicker: String, title: String, message: String, targetPackage: String) {
        if (!Settings.canDrawOverlays(this)) {
            Log.w(TAG, "Cannot draw overlay: SYSTEM_ALERT_WINDOW permission not granted")
            return
        }
        removeOverlay()
        currentBlockedPackage = targetPackage

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            // Not touch-modal: the overlay captures every touch
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
            PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.CENTER }

        val root = FrameLayout(this).apply {
            setBackgroundColor(VetoStyle.INK)
            setOnTouchListener { _, _ -> true }
        }
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            val pad = dpToPx(32)
            setPadding(pad, 0, pad, 0)
        }
        root.addView(column, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        ))

        val stamp = StampView(this, "VETOED")
        column.addView(stamp, LinearLayout.LayoutParams(dpToPx(208), dpToPx(208)).apply {
            bottomMargin = dpToPx(28)
        })

        column.addView(VetoStyle.label(this, kicker, VetoStyle.VETO), wrap(bottom = 10))

        column.addView(TextView(this).apply {
            text = title
            setTextColor(VetoStyle.BONE)
            textSize = 40f
            typeface = VetoStyle.display(this@VetoForegroundService)
            gravity = Gravity.CENTER
        }, wrap(bottom = 8))

        column.addView(TextView(this).apply {
            text = message
            setTextColor(VetoStyle.BONE_DIM)
            textSize = 15f
            typeface = VetoStyle.body(this@VetoForegroundService)
            gravity = Gravity.CENTER
            setLineSpacing(0f, 1.25f)
        }, wrap(bottom = 36))

        val back = VetoStyle.button(this, "Back to home screen", filled = true).apply {
            setOnClickListener {
                val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(homeIntent)
                removeOverlay()
            }
        }
        column.addView(back, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dpToPx(56)
        ))

        try {
            windowManager?.addView(root, params)
            overlayView = root
            VetoStyle.slam(stamp, startDelay = 80)
            Log.d(TAG, "Block overlay drawn for $targetPackage ($kicker)")
        } catch (e: Exception) {
            currentBlockedPackage = null
            Log.e(TAG, "Failed to add window overlay: ${e.message}")
        }
    }

    private fun wrap(bottom: Int) = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.WRAP_CONTENT,
        LinearLayout.LayoutParams.WRAP_CONTENT
    ).apply { bottomMargin = dpToPx(bottom) }

    private fun removeOverlay() {
        overlayView?.let {
            try {
                windowManager?.removeView(it)
            } catch (_: Exception) {}
            Log.d(TAG, "Limit overlay removed")
        }
        overlayView = null
        currentBlockedPackage = null
    }

    private fun dpToPx(dp: Int): Int {
        val density = resources.displayMetrics.density
        return (dp * density).toInt()
    }

    class AppLimitRule(
        val packageName: String,
        val appName: String,
        val limitMinutes: Int,
        val isActive: Boolean
    )

    private fun getAppLimits(): List<AppLimitRule> {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val jsonStr = prefs.getString("flutter.veto_app_limits", null) ?: return emptyList()
        return try {
            val arr = JSONArray(jsonStr)
            val list = mutableListOf<AppLimitRule>()
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                val packName = obj.getString("packageName")
                val appName = obj.optString("appName", packName)
                val limit = obj.getInt("dailyLimitMinutes")
                val active = obj.optBoolean("isActive", true)
                list.add(AppLimitRule(packName, appName, limit, active))
            }
            list
        } catch (e: Exception) {
            Log.e(TAG, "Failed to parse app limits: ${e.message}")
            emptyList()
        }
    }
}
