package com.veto.veto

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast

/**
 * VetoAccessibilityService — Deep Node Interceptor.
 *
 * Hooks into TYPE_WINDOW_CONTENT_CHANGED to detect and block features
 * within apps (e.g., YouTube Shorts, Instagram Reels) without blocking
 * the entire app.
 *
 * CRITICAL PERFORMANCE CONSTRAINTS:
 * 1. 300ms throttle via Handler.postDelayed — at most one scan per 300ms in a
 *    scroll burst triggers traversal. Without this, CPU would spike to 30%+.
 * 2. Package-level early-return — if no rules target the current package,
 *    zero work is done (< 0.01ms per event).
 * 3. findAccessibilityNodeInfosByText() is used instead of full tree walk —
 *    Android framework handles the O(n) traversal natively, which is
 *    significantly faster than manual recursion from Kotlin.
 * 4. The accessibility_service_config.xml filters events at the OS level
 *    to only YouTube and Instagram — we receive ZERO events from other apps.
 */
class VetoAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "VetoAccessibility"
        const val ACTION_RELOAD_RULES = "com.veto.veto.RELOAD_RULES"
        private const val DEBOUNCE_MS = 300L
        private const val COOLDOWN_MS = 2000L // Prevent rapid back-press spam
        private val INSTAGRAM_REELS_PLAYER_IDS = listOf(
            "clips_viewer_container",
            "clips_viewer_view_pager",
            "root_clips_layout",
            "reels_viewer",
        )
    }

    private lateinit var rulesEngine: VetoRulesEngine
    private val handler = Handler(Looper.getMainLooper())
    private var pendingRunnable: Runnable? = null
    private var lastBlockTimestamp = 0L
    private var overlayView: View? = null

    // Cached rules — reloaded on broadcast from MainActivity
    private var cachedRules: Map<String, List<String>> = emptyMap()


    /**
     * BroadcastReceiver to reload rules when the Flutter UI toggles a deep block.
     * Flow: Flutter toggle → MethodChannel → MainActivity writes SharedPrefs
     *       → sends broadcast → this receiver → reload cachedRules
     */
    private val rulesReloadReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            Log.d(TAG, "Broadcast received: reloading rules")
            reloadRules()
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "Accessibility Service connected")
        rulesEngine = VetoRulesEngine(this)
        reloadRules()

        // Register broadcast receiver for real-time rule updates
        val filter = IntentFilter(ACTION_RELOAD_RULES)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(rulesReloadReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(rulesReloadReceiver, filter)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        if (!::rulesEngine.isInitialized) return

        val packageName = event.packageName?.toString() ?: return

        val directivesEnabled = isDirectivesEnabled()

        // 4. Wildcard rules and Deep Blocks
        val targets = cachedRules[packageName]
        if (!targets.isNullOrEmpty()) {
            if (targets.contains(VetoRulesEngine.WILDCARD) && rulesEngine.isLockdownActive()) {
                // Whole-app block: only enforced while a focus lockdown is running
                Log.d(TAG, "Blocking entire application $packageName during active lockdown")
                executeBlock("Application Blocked")
                return
            }
            val deepTargets = targets.filter { it != VetoRulesEngine.WILDCARD }
            if (deepTargets.isNotEmpty() && directivesEnabled) {
                // Deep block rule: runs whenever directives are enabled (lockdown or not).
                // Throttle, don't debounce: a playing video fires content-changed
                // events non-stop, so waiting for a quiet 300 ms would never scan.
                if (pendingRunnable == null) {
                    val runnable = Runnable {
                        pendingRunnable = null
                        performNodeScan(packageName, deepTargets)
                    }
                    pendingRunnable = runnable
                    handler.postDelayed(runnable, DEBOUNCE_MS)
                }
            }
        }
    }

    /**
     * Scan the current window's node tree for target content descriptions.
     * Uses findAccessibilityNodeInfosByText() for efficient framework-level search.
     */
    private fun performNodeScan(packageName: String, targets: List<String>) {
        val rootNode = rootInActiveWindow ?: return

        try {
            for (target in targets) {
                // Search by text content — framework does the tree walk
                val matchingNodes = rootNode.findAccessibilityNodeInfosByText(target)

                if (matchingNodes.isNullOrEmpty()) {
                    // Try layout matching if direct text query is empty
                    if (checkNodeTreeForLayout(rootNode, packageName)) {
                        return
                    }
                    continue
                }

                // Validate: check if any matching node is actually visible/relevant
                for (node in matchingNodes) {
                    if (isRelevantNode(node, target, packageName)) {
                        Log.d(TAG, "Blocking triggered by node target matching '$target' in $packageName")
                        executeBlock(target)
                        recycleNodes(matchingNodes)
                        return
                    }
                }
                recycleNodes(matchingNodes)
            }
            
            // Also check layouts directly in case text search failed
            checkNodeTreeForLayout(rootNode, packageName)
            
        } catch (e: Exception) {
            Log.e(TAG, "Node scan traversal failed: ${e.message}")
        } finally {
            rootNode.recycle() // Guarantee rootNode is recycled to prevent binder leaks
        }
    }

    /**
     * Fallback layout scanner that checks node view IDs for direct player containers.
     * Uses fast view ID search first, then falls back to a safe recursive walk.
     */
    private fun checkNodeTreeForLayout(rootNode: AccessibilityNodeInfo, packageName: String): Boolean {
        val targets = when (packageName) {
            "com.google.android.youtube" -> listOf(
                "com.google.android.youtube:id/shorts_player",
                "com.google.android.youtube:id/shorts_video_layout",
                "com.google.android.youtube:id/reel_container",
                "com.google.android.youtube:id/shorts_control_container"
            )
            // Only the full-screen Reels player. Instagram also uses "reels" for
            // the Stories tray and "clips_tab" for the always-visible tab button.
            "com.instagram.android" -> INSTAGRAM_REELS_PLAYER_IDS.map { "com.instagram.android:id/$it" }
            else -> emptyList()
        }

        // 1. Fast path: search by exact view ID using framework-level search
        for (viewId in targets) {
            val matchingNodes = rootNode.findAccessibilityNodeInfosByViewId(viewId)
            // Apps keep off-screen tabs alive (Instagram keeps the Reels pager
            // attached while you're on Home), so only visible nodes count.
            if (!matchingNodes.isNullOrEmpty() && matchingNodes.any { it.isVisibleToUser }) {
                Log.d(TAG, "Blocking triggered by fast view ID match: $viewId")
                executeBlock(if (packageName == "com.google.android.youtube") "YouTube Shorts" else "Instagram Reels")
                recycleNodes(matchingNodes)
                return true
            }
            recycleNodes(matchingNodes)
        }

        // 2. Slow path: safe depth-first search recursive traversal that recycles all child nodes
        return scanTreeRecursively(rootNode, packageName)
    }

    /**
     * Recursively traverses layout nodes, immediately recycling child instances to avoid binder leaks.
     */
    private fun scanTreeRecursively(node: AccessibilityNodeInfo?, packageName: String): Boolean {
        if (node == null || !node.isVisibleToUser) return false
        val viewId = node.viewIdResourceName ?: ""

        if (packageName == "com.google.android.youtube") {
            if (viewId.contains("shorts_player") || 
                viewId.contains("shorts_video_layout") || 
                viewId.contains("reel_container") ||
                viewId.contains("shorts_control_container")) {
                Log.d(TAG, "Blocking triggered by YouTube layout ID (traversal): $viewId")
                executeBlock("YouTube Shorts Player")
                return true
            }
        } else if (packageName == "com.instagram.android") {
            if (isInstagramReelsPlayer(viewId)) {
                Log.d(TAG, "Blocking triggered by Instagram layout ID (traversal): $viewId")
                executeBlock("Instagram Reels Player")
                return true
            }
        }

        val childCount = node.childCount
        for (i in 0 until childCount) {
            val child = node.getChild(i) ?: continue
            val found = scanTreeRecursively(child, packageName)
            child.recycle() // Clean up child node immediately
            if (found) return true
        }

        return false
    }

    /**
     * Validate that a found node is actually the target feature tab/section,
     * not just any text that happens to contain the word.
     */
    private fun isRelevantNode(node: AccessibilityNodeInfo, target: String, packageName: String): Boolean {
        if (!node.isVisibleToUser) return false
        val contentDesc = node.contentDescription?.toString() ?: ""
        val viewId = node.viewIdResourceName ?: ""
        val text = node.text?.toString() ?: ""

        val isDescMatch = contentDesc.contains(target, ignoreCase = true)
        val isTextMatch = text.contains(target, ignoreCase = true)

        val isSelected = node.isSelected || node.isChecked

        // For player layout components, we don't require selections
        val isPlayerLayout = when (packageName) {
            "com.google.android.youtube" -> {
                viewId.contains("shorts", ignoreCase = true) || 
                viewId.contains("reel_container", ignoreCase = true)
            }
            "com.instagram.android" -> isInstagramReelsPlayer(viewId)
            else -> false
        }

        if (isPlayerLayout) return true

        // Instagram: only the Reels tab itself counts, and only when it's the
        // selected tab. Videos inside the home feed are labelled "Instagram Reels"
        // and get "selected" while autoplaying — those must not trigger a block.
        if (packageName == "com.instagram.android") {
            return viewId.endsWith(":id/clips_tab") && node.isSelected
        }

        return when {
            viewId.contains("shorts_pivot_header", ignoreCase = true) -> true
            isDescMatch && isSelected -> true
            isTextMatch && isSelected -> true
            else -> false
        }
    }

    /**
     * Execute the block action: GLOBAL_ACTION_BACK + popup message overlay.
     */
    /** Ids that exist only inside Instagram's full-screen Reels viewer (checked on Instagram 2026-11). */
    private fun isInstagramReelsPlayer(viewId: String): Boolean =
        INSTAGRAM_REELS_PLAYER_IDS.any { viewId.endsWith(":id/$it") }

    private fun executeBlock(target: String) {
        val now = System.currentTimeMillis()
        if (now - lastBlockTimestamp < COOLDOWN_MS) return
        lastBlockTimestamp = now

        // Navigate back — this exits the blocked feature
        performGlobalAction(GLOBAL_ACTION_BACK)

        // Show the beautiful native glassmorphic block overlay
        showBlockOverlay(target)
    }

    /**
     * Build and draw a beautiful native glassmorphic card overlay using accessibility window manager.
     */
    private fun showBlockOverlay(target: String) {
        handler.post {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            
            // Remove previous overlay if any
            overlayView?.let {
                try {
                    wm.removeView(it)
                } catch (e: Exception) {
                    // Ignore
                }
                overlayView = null
            }

            // Outer wrapper FrameLayout
            val container = FrameLayout(this)

            // Setup LayoutParams for accessibility overlay (draws over all apps without SYSTEM_ALERT_WINDOW permission)
            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                        WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.BOTTOM
                y = dpToPx(80) // Margin from bottom navigation/gesture area
                windowAnimations = android.R.style.Animation_InputMethod // Smooth slide up/down transition
            }

            // Ink card with a small stamp on the left — Veto's block receipt
            val card = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                val pad = dpToPx(16)
                setPadding(pad, pad, dpToPx(20), pad)
                background = GradientDrawable().apply {
                    setColor(VetoStyle.INK_RAISED)
                    cornerRadius = dpToPx(14).toFloat()
                    setStroke(dpToPx(1), VetoStyle.RULE)
                }
                elevation = dpToPx(12).toFloat()
            }
            val cardParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                val margin = dpToPx(16)
                setMargins(margin, 0, margin, 0)
            }
            container.addView(card, cardParams)

            val stamp = StampView(this, "VETO")
            card.addView(stamp, LinearLayout.LayoutParams(dpToPx(56), dpToPx(56)).apply {
                rightMargin = dpToPx(16)
            })

            val texts = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            card.addView(texts, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))

            texts.addView(VetoStyle.label(this, "Vetoed · $target", VetoStyle.VETO, 10f).apply {
                gravity = Gravity.START
            })
            texts.addView(TextView(this).apply {
                text = if (target == "Application Blocked") "Not during a focus lockdown."
                       else "This part of the app is switched off."
                setTextColor(VetoStyle.BONE)
                textSize = 15f
                typeface = VetoStyle.bodyStrong(this@VetoAccessibilityService)
            }, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dpToPx(4) })

            // Add view to window manager
            try {
                wm.addView(container, params)
                overlayView = container
                VetoStyle.slam(stamp, startDelay = 140)

                // Auto-dismiss in 3 seconds
                handler.postDelayed({
                    removeOverlay(container)
                }, 3000L)
            } catch (e: Exception) {
                Log.e(TAG, "Error displaying overlay: ${e.message}")
            }
        }
    }

    private fun removeOverlay(view: View) {
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        try {
            wm.removeView(view)
            if (overlayView == view) {
                overlayView = null
            }
        } catch (e: Exception) {
            // Ignore (already removed or context destroyed)
        }
    }

    private fun dpToPx(dp: Int): Int {
        val density = resources.displayMetrics.density
        return (dp * density).toInt()
    }

    class AppLimitRule(
        val packageName: String,
        val limitMinutes: Int,
        val isActive: Boolean
    )

    private fun isDirectivesEnabled(): Boolean {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return prefs.getBoolean("flutter.veto_system_directives_enabled", true)
    }


    /**
     * Reload rules from SharedPreferences into memory cache.
     * Called on service start and when broadcast received from MainActivity.
     */
    private fun reloadRules() {
        cachedRules = rulesEngine.getActiveRules()
    }

    /**
     * Recycle accessibility node info objects to prevent memory leaks.
     */
    private fun recycleNodes(nodes: List<AccessibilityNodeInfo>?) {
        nodes?.forEach {
            try {
                @Suppress("DEPRECATION")
                it.recycle()
            } catch (_: Exception) {
                // Already recycled — ignore
            }
        }
    }

    override fun onInterrupt() {
        pendingRunnable?.let { handler.removeCallbacks(it) }
        pendingRunnable = null
    }

    override fun onDestroy() {
        super.onDestroy()
        pendingRunnable?.let { handler.removeCallbacks(it) }
        try {
            unregisterReceiver(rulesReloadReceiver)
        } catch (_: Exception) {
            // Receiver wasn't registered — ignore
        }
    }
}
