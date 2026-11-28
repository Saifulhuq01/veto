package com.veto.veto

import android.content.Context
import org.json.JSONObject
import java.util.Calendar

/**
 * Native view of the Bedtime settings that Flutter stores as JSON under
 * `flutter.veto_bedtime_settings`. During the bedtime window Veto behaves as
 * if a lockdown were running (blocked apps stay locked), even when the app
 * itself isn't open.
 */
object VetoBedtime {

    data class Settings(
        val enabled: Boolean,
        val startMinutes: Int,
        val endMinutes: Int,
        val enableDnd: Boolean,
    )

    fun settings(context: Context): Settings? {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val json = prefs.getString("flutter.veto_bedtime_settings", null) ?: return null
        return try {
            val o = JSONObject(json)
            Settings(
                enabled = o.optBoolean("isEnabled", false),
                startMinutes = o.optInt("startHour", 22) * 60 + o.optInt("startMinute", 0),
                endMinutes = o.optInt("endHour", 7) * 60 + o.optInt("endMinute", 0),
                enableDnd = o.optBoolean("enableDnd", true),
            )
        } catch (_: Exception) {
            null
        }
    }

    /** True when bedtime is enabled and the current time is inside its window. */
    fun isActiveNow(context: Context, now: Calendar = Calendar.getInstance()): Boolean {
        val s = settings(context) ?: return false
        if (!s.enabled || s.startMinutes == s.endMinutes) return false
        val m = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        return if (s.startMinutes > s.endMinutes) {
            m >= s.startMinutes || m < s.endMinutes // crosses midnight, e.g. 22:00–07:00
        } else {
            m >= s.startMinutes && m < s.endMinutes
        }
    }

    /** "07:00"-style end of the current window, for messages. */
    fun endLabel(context: Context): String {
        val s = settings(context) ?: return ""
        return "%02d:%02d".format(s.endMinutes / 60, s.endMinutes % 60)
    }
}
