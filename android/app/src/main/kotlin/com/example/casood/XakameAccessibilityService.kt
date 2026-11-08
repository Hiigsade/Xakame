package com.example.casood

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Ultra-Surgical Accessibility Service:
 * 1. Condition 0: 0ms instant interception for blocked apps whose limit is reached
 *    or during Focus Mode.
 * 2. Condition 1: Uninstaller confirmation dialogs for XAKAME ONLY with immediate HOME collapse
 *    and atomic debounce lock to prevent flickering.
 * 3. Condition 2: ULTRA-SURGICAL Settings Guard: Intercepts ONLY Xakame's specific App Info / Permission / Overlay
 *    screens (Settings -> Apps -> Xakame, Appear on top for Xakame).
 *    Display, Wi-Fi, Sound, Kick, and all other apps' settings are 100% freely accessible.
 */
class XakameAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile var isRunning = false
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        isRunning = true
        serviceInfo = serviceInfo.apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                    AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
            notificationTimeout = 0
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
    }

    override fun onInterrupt() {}

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val rawPkg = event.packageName?.toString() ?: return
        val pkg = rawPkg.lowercase()

        // STRICT EXEMPTION: Never intercept Xakame itself, com.example.casood, or System UI
        if (rawPkg == packageName || pkg == "com.example.casood" || pkg == packageName.lowercase() || pkg == "com.android.systemui") {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        // ── Condition 0: Blocked Apps 0ms Interception (Bug 1 Fix) ──
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            if (pkg != packageName.lowercase() && pkg != "com.example.casood") {
                if (BlockerService.isPackageBlockedAndLimitReached(rawPkg, applicationContext)) {
                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    // Collapse the blocked app to Home immediately before it can render a single frame
                    performGlobalAction(GLOBAL_ACTION_HOME)

                    val usageMs = BlockerService.getPackageUsageMs(rawPkg, applicationContext)
                    triggerBlockedAppOverlay(rawPkg, usageMs)
                    return
                }
            }
        }

        // ── Tamper / Uninstall Protection: ONLY evaluated for System Installer or System Settings ──
        val isInstaller = isInstallerPackage(pkg)
        val isSettings = isSettingsPackage(pkg)

        if (!isInstaller && !isSettings) {
            BlockerService.isXakameSettingsBlocked = false
            BlockerService.isXakameUninstallBlocked = false
            return
        }

        // Only enforce protection for installer / settings when Active Enforcement State is true
        if (!BlockerService.isEnforcementActive(applicationContext)) {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        val rootNode = rootInActiveWindow ?: event.source ?: return
        try {
            val texts = mutableListOf<String>()
            collectNodeTexts(rootNode, texts)
            val fullText = texts.joinToString(" ").lowercase()

            // STRICT REQUIREMENT: Must explicitly reference Xakame!
            // If it does NOT reference Xakame, do absolutely nothing (allow it).
            val hasXakame = fullText.contains("xakame") ||
                    fullText.contains("casood") ||
                    fullText.contains("com.example.casood")

            if (!hasXakame) {
                BlockerService.isXakameSettingsBlocked = false
                BlockerService.isXakameUninstallBlocked = false
                return
            }

            // ── Package Installer Uninstaller Confirmation Dialog for Xakame ONLY ──
            if (isInstaller) {
                val hasUninstallAction = fullText.contains("uninstall") ||
                        fullText.contains("tirtir") ||
                        fullText.contains("delete") ||
                        fullText.contains("remove")

                if (hasUninstallAction) {
                    BlockerService.isXakameUninstallBlocked = true
                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    // Immediately collapse to Home screen to dismiss the uninstaller dialog before it flashes
                    performGlobalAction(GLOBAL_ACTION_HOME)

                    triggerStrictOverlay(isSettings = false)
                    return
                }
            }

            // ── ULTRA-SURGICAL Xakame-Only Settings Guard ──
            if (isSettings) {
                val isAppDetailsOrPermissionPage = fullText.contains("force stop") ||
                        fullText.contains("xoog ku jooji") ||
                        fullText.contains("appear on top") ||
                        fullText.contains("display over other apps") ||
                        fullText.contains("muuji dusha sare") ||
                        fullText.contains("allow display over other apps") ||
                        fullText.contains("permit usage access") ||
                        fullText.contains("usage access") ||
                        fullText.contains("xogta isticmaalka") ||
                        fullText.contains("clear data") ||
                        fullText.contains("storage") ||
                        fullText.contains("uninstall") ||
                        fullText.contains("tirtir") ||
                        fullText.contains("permissions") ||
                        fullText.contains("ogolaansho") ||
                        fullText.contains("special app access") ||
                        fullText.contains("modify system settings") ||
                        fullText.contains("battery")

                if (isAppDetailsOrPermissionPage) {
                    BlockerService.isXakameSettingsBlocked = true

                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    // 1. Instantly collapse to Home Screen
                    performGlobalAction(GLOBAL_ACTION_HOME)

                    // 2. Show Strict Protection Overlay for Xakame Settings
                    triggerStrictOverlay(isSettings = true)
                    return
                } else {
                    BlockerService.isXakameSettingsBlocked = false
                }
            }
        } finally {
            rootNode.recycle()
        }
    }

    private fun isInstallerPackage(pkg: String): Boolean {
        return pkg == "com.google.android.packageinstaller" ||
                pkg == "com.android.packageinstaller" ||
                pkg == "com.samsung.android.packageinstaller" ||
                pkg.endsWith(".packageinstaller")
    }

    private fun isSettingsPackage(pkg: String): Boolean {
        return pkg == "com.android.settings" ||
                pkg == "com.google.android.settings" ||
                pkg == "com.android.permissioncontroller" ||
                pkg == "com.google.android.permissioncontroller" ||
                pkg == "com.miui.permcenter" ||
                pkg == "com.samsung.android.lool"
    }

    private fun collectNodeTexts(node: AccessibilityNodeInfo?, list: MutableList<String>, depth: Int = 0) {
        if (node == null || depth > 10) return
        node.text?.toString()?.let { if (it.isNotBlank()) list.add(it) }
        node.contentDescription?.toString()?.let { if (it.isNotBlank()) list.add(it) }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectNodeTexts(child, list, depth + 1)
            child.recycle()
        }
    }

    private fun triggerStrictOverlay(isSettings: Boolean) {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("showHardLock", true)
            putExtra("blockedPackage", if (isSettings) "com.android.settings" else "com.android.packageinstaller")
            putExtra("todayUsageMs", 0L)
            putExtra("isSettingsBlocked", isSettings)
            putExtra("isUninstallBlocked", !isSettings)
        }
        startActivity(intent)
    }

    private fun triggerBlockedAppOverlay(blockedPkg: String, usageMs: Long) {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("showHardLock", true)
            putExtra("blockedPackage", blockedPkg)
            putExtra("todayUsageMs", usageMs)
            putExtra("isSettingsBlocked", false)
            putExtra("isUninstallBlocked", false)
        }
        startActivity(intent)
    }
}
