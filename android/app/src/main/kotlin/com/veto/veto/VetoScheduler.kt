package com.veto.veto

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONObject
import java.util.Calendar

/**
 * Daily reminder notifications requested from Flutter
 * (`scheduleNotification` / `cancelNotification`), e.g. the bedtime
 * wind-down reminder. Schedules are persisted so they survive reboots.
 */
object VetoScheduler {
    private const val TAG = "VetoScheduler"
    private const val PREFS = "veto_scheduled_notifications"
    const val ACTION_SCHEDULED = "com.veto.veto.SCHEDULED_NOTIFICATION"

    fun schedule(context: Context, id: Int, title: String, body: String, hour: Int, minute: Int, repeating: Boolean) {
        val entry = JSONObject()
            .put("title", title).put("body", body)
            .put("hour", hour).put("minute", minute).put("repeating", repeating)
        prefs(context).edit().putString(id.toString(), entry.toString()).apply()
        arm(context, id, entry)
    }

    fun cancel(context: Context, id: Int) {
        prefs(context).edit().remove(id.toString()).apply()
        alarmManager(context).cancel(pendingIntent(context, id, null))
    }

    /** Re-arm everything (after boot, app update, or after a repeating one fired). */
    fun rearmAll(context: Context) {
        prefs(context).all.forEach { (key, value) ->
            val id = key.toIntOrNull() ?: return@forEach
            try {
                arm(context, id, JSONObject(value as String))
            } catch (e: Exception) {
                Log.w(TAG, "Bad schedule $key: ${e.message}")
            }
        }
    }

    /** Called by VetoAlarmReceiver when a scheduled notification fires. */
    fun onFired(context: Context, id: Int): Pair<String, String>? {
        val json = prefs(context).getString(id.toString(), null) ?: return null
        val entry = JSONObject(json)
        if (entry.optBoolean("repeating", false)) arm(context, id, entry) else cancel(context, id)
        return entry.optString("title") to entry.optString("body")
    }

    private fun arm(context: Context, id: Int, entry: JSONObject) {
        val hour = Math.floorMod(entry.optInt("hour"), 24)
        val minute = Math.floorMod(entry.optInt("minute"), 60)
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        val am = alarmManager(context)
        val pi = pendingIntent(context, id, entry)
        val exactAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exactAllowed) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pi)
        }
        Log.d(TAG, "Armed #$id for ${next.time} (exact=$exactAllowed)")
    }

    private fun pendingIntent(context: Context, id: Int, entry: JSONObject?): PendingIntent {
        val intent = Intent(context, VetoAlarmReceiver::class.java).apply {
            action = ACTION_SCHEDULED
            putExtra("scheduled_id", id)
            entry?.let {
                putExtra("title", it.optString("title"))
                putExtra("body", it.optString("body"))
            }
        }
        return PendingIntent.getBroadcast(
            context, 50_000 + id, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private fun alarmManager(context: Context) = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
}
