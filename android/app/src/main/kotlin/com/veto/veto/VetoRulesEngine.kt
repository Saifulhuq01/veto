package com.veto.veto

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * SharedPreferences-backed rules engine for Veto deep node blocking.
 *
 * Data format in SharedPreferences (JSON):
 * {
 *   "com.google.android.youtube": ["Shorts", "shorts_pivot_header"],
 *   "com.instagram.android": ["Reels", "reels_tab"]
 * }
 *
 * Both the Flutter UI (via MethodChannel → MainActivity) and the
 * AccessibilityService read from the same preference file.
 * SharedPreferences is process-safe with MODE_PRIVATE for same-process access.
 */
class VetoRulesEngine(private val context: Context) {

    companion object {
        private const val PREFS_NAME = "veto_rules"
        private const val KEY_DEEP_BLOCKS = "veto_deep_block_rules"
        // Whole-app blocks ("*" rules) live in their own set so they can never
        // overwrite (or be erased together with) a package's deep-block targets.
        private const val KEY_APP_BLOCKS = "veto_app_block_packages"
        const val WILDCARD = "*"
    }

    private val prefs: SharedPreferences
        get() = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    /**
     * Get all active deep block rules.
     * Returns a map of packageName → list of target node texts.
     */
    fun getActiveRules(): Map<String, List<String>> {
        migrateLegacyWildcards()
        val result = mutableMapOf<String, MutableList<String>>()
        val obj = getActiveRulesRaw()
        obj.keys().forEach { key ->
            val arr = obj.optJSONArray(key) ?: return@forEach
            val targets = mutableListOf<String>()
            for (i in 0 until arr.length()) {
                val t = arr.optString(i)
                if (t.isNotEmpty() && t != WILDCARD) targets.add(t)
            }
            if (targets.isNotEmpty()) result[key] = targets
        }
        for (pkg in getAppBlocks()) {
            result.getOrPut(pkg) { mutableListOf() }.add(WILDCARD)
        }
        return result
    }

    /**
     * Set or remove a deep block rule for a specific package.
     *
     * @param packageName The target app package name
     * @param targets List of node text strings to match (e.g., ["Shorts"])
     * @param enabled Whether to enable or disable this rule
     */
    fun setRule(packageName: String, targets: List<String>, enabled: Boolean) {
        migrateLegacyWildcards()
        if (targets.size == 1 && targets[0] == WILDCARD) {
            val blocks = getAppBlocks().toMutableSet()
            if (enabled) blocks.add(packageName) else blocks.remove(packageName)
            prefs.edit().putStringSet(KEY_APP_BLOCKS, blocks).apply()
            return
        }

        val current = getActiveRulesRaw()

        if (enabled && targets.isNotEmpty()) {
            val arr = JSONArray()
            targets.forEach { arr.put(it) }
            current.put(packageName, arr)
        } else {
            current.remove(packageName)
        }

        prefs.edit()
            .putString(KEY_DEEP_BLOCKS, current.toString())
            .apply()
    }

    /**
     * Get the raw JSON string for MethodChannel return.
     */
    fun getActiveRulesJson(): String {
        val obj = JSONObject()
        getActiveRules().forEach { (pkg, targets) -> obj.put(pkg, JSONArray(targets)) }
        return obj.toString()
    }

    /**
     * Check if any rules exist for a specific package.
     * Used by AccessibilityService for fast early-return.
     */
    fun hasRulesForPackage(packageName: String): Boolean {
        val rules = getActiveRules()
        return rules.containsKey(packageName)
    }

    /**
     * Get target texts for a specific package.
     */
    fun getTargetsForPackage(packageName: String): List<String> {
        return getActiveRules()[packageName] ?: emptyList()
    }

    /**
     * A lockdown counts as active only until its scheduled end. The Dart timer
     * normally clears the flag, but if Android kills Veto mid-session nothing
     * would — so we also honour the end time Flutter persisted.
     */
    fun isLockdownActive(): Boolean =
        isManualLockdownActive() || VetoBedtime.isActiveNow(context)

    /** A lockdown the user started (or that a planner notification started). */
    fun isManualLockdownActive(): Boolean {
        if (!prefs.getBoolean("is_lockdown_active", false)) return false
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val endEpoch = try {
            flutterPrefs.getLong("flutter.lockdown_end_time", 0L)
        } catch (_: ClassCastException) {
            0L
        }
        if (endEpoch > 0L && System.currentTimeMillis() > endEpoch) {
            setLockdownActive(false)
            return false
        }
        return true
    }

    fun setLockdownActive(active: Boolean) {
        prefs.edit().putBoolean("is_lockdown_active", active).apply()
    }

    private fun getAppBlocks(): Set<String> =
        prefs.getStringSet(KEY_APP_BLOCKS, emptySet()) ?: emptySet()

    /** Older builds stored whole-app blocks as `pkg: ["*"]` inside the deep-rule map. */
    private fun migrateLegacyWildcards() {
        val raw = getActiveRulesRaw()
        val moved = mutableListOf<String>()
        raw.keys().forEach { key ->
            val arr = raw.optJSONArray(key)
            if (arr != null && (0 until arr.length()).any { arr.optString(it) == WILDCARD }) moved.add(key)
        }
        if (moved.isEmpty()) return
        val blocks = getAppBlocks().toMutableSet()
        moved.forEach { pkg ->
            val arr = raw.getJSONArray(pkg)
            val rest = JSONArray()
            for (i in 0 until arr.length()) if (arr.optString(i) != WILDCARD) rest.put(arr.optString(i))
            if (rest.length() == 0) raw.remove(pkg) else raw.put(pkg, rest)
            blocks.add(pkg)
        }
        prefs.edit()
            .putString(KEY_DEEP_BLOCKS, raw.toString())
            .putStringSet(KEY_APP_BLOCKS, blocks)
            .apply()
    }

    private fun getActiveRulesRaw(): JSONObject {
        val json = prefs.getString(KEY_DEEP_BLOCKS, null) ?: return JSONObject()
        return try {
            JSONObject(json)
        } catch (e: Exception) {
            JSONObject()
        }
    }
}
