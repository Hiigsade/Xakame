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
        @Volatile var lastXakameLauncherTouchTime = 0L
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
        if (rawPkg == packageName || pkg == "com.example.casood" || pkg == "so.xakame.app" || pkg == packageName.lowercase() || pkg == "com.android.systemui") {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        // ── Condition 0: Blocked Apps 0ms Interception (Bug 1 Fix) ──
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            if (pkg != packageName.lowercase() && pkg != "com.example.casood" && pkg != "so.xakame.app") {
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

        // ── Tamper / Uninstall Protection: Evaluated for Installer, Settings, or Launcher Popups ──
        val isInstaller = isInstallerPackage(pkg)
        val isSettings = isSettingsPackage(pkg)
        val isLauncher = isLauncherPackage(pkg)

        if (!isInstaller && !isSettings && !isLauncher) {
            BlockerService.isXakameSettingsBlocked = false
            BlockerService.isXakameUninstallBlocked = false
            return
        }

        // Only enforce protection for installer / settings / launcher when Active Enforcement State is true
        if (!BlockerService.isEnforcementActive(applicationContext)) {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        val rootNode = rootInActiveWindow ?: event.source ?: return
        try {
            val texts = mutableListOf<String>()
            collectNodeTexts(rootNode, texts)
            val fullText = texts.joinToString(" ").lowercase()

            // ── C6: Launcher Long-Press Detection on Xakame Icon / Shortcut Popup ──
            if (isLauncher) {
                val hasXakameInLauncher = fullText.contains("xakame") ||
                        fullText.contains("casood") ||
                        fullText.contains("com.example.casood") ||
                        fullText.contains("so.xakame.app")

                val hasUninstallOrInfoInLauncher = fullText.contains("uninstall") ||
                        fullText.contains("app info") ||
                        fullText.contains("application info") ||
                        fullText.contains("remove") ||
                        fullText.contains("tirtir") ||
                        fullText.contains("xogta app-ka")

                // If user long-pressed Xakame and the shortcut menu popped up, track timestamp & block
                if (hasXakameInLauncher && hasUninstallOrInfoInLauncher) {
                    lastXakameLauncherTouchTime = System.currentTimeMillis()
                    BlockerService.isXakameUninstallBlocked = true
                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    triggerStrictOverlay(isSettings = false)
                    return
                }
                return
            }

            // ── Package Installer Uninstaller Confirmation Dialog for Xakame ONLY ──
            if (isInstaller) {
                val hasUninstallAction = fullText.contains("uninstall") ||
                        fullText.contains("tirtir") ||
                        fullText.contains("delete") ||
                        fullText.contains("remove")

                val hasExplicitXakame = fullText.contains("xakame") ||
                        fullText.contains("casood") ||
                        fullText.contains("com.example.casood") ||
                        fullText.contains("so.xakame.app")

                // Fix C6: Also block if uninstaller dialog opened within 2500ms of tapping Xakame in launcher,
                // even if the OEM dialog only displays an icon without the text "Xakame"!
                val isRecentLauncherTouch = (System.currentTimeMillis() - lastXakameLauncherTouchTime) < 2500L

                // Fix C6: Immediately block uninstaller dialog for Xakame!
                // We do NOT performGlobalAction(HOME) here because sending Home minimizes the dialog
                // and hides MainActivity behind the launcher, causing a delay before the lock screen appears.
                // Instead, launch the HardLock overlay directly over the uninstaller dialog immediately!
                if (hasUninstallAction && (hasExplicitXakame || isRecentLauncherTouch)) {
                    BlockerService.isXakameUninstallBlocked = true
                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    triggerStrictOverlay(isSettings = false)
                    return
                }
                return
            }

            // ── ULTRA-SURGICAL Xakame-Only Settings Guard ──
            if (isSettings) {
                // STRICT REQUIREMENT: Must explicitly reference Xakame!
                // If it does NOT reference Xakame, do absolutely nothing (allow Display, Wi-Fi, other apps freely).
                val hasXakame = fullText.contains("xakame") ||
                        fullText.contains("casood") ||
                        fullText.contains("com.example.casood") ||
                        fullText.contains("so.xakame.app")

                if (!hasXakame) {
                    BlockerService.isXakameSettingsBlocked = false
                    BlockerService.isXakameUninstallBlocked = false
                    return
                }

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
                        fullText.contains("battery") ||
                        fullText.contains("accessibility") ||
                        fullText.contains("fududeynta") ||
                        fullText.contains("fududaynta") ||
                        fullText.contains("downloaded apps") ||
                        fullText.contains("downloaded services") ||
                        fullText.contains("installed apps") ||
                        fullText.contains("installed services") ||
                        fullText.contains("adeegyada la soo dejiyay") ||
                        fullText.contains("use xakame") ||
                        fullText.contains("use service") ||
                        fullText.contains("isticmaal xakame") ||
                        fullText.contains("stop xakame") ||
                        fullText.contains("turn off xakame") ||
                        fullText.contains("turn off") ||
                        fullText.contains("deactivate") ||
                        fullText.contains("jooji") ||
                        fullText.contains("dami") ||
                        fullText.contains("adeeggan wuxuu xakame ka caawiyaa") ||
                        fullText.contains("xadkaaga iyo ballantaada")

                if (isAppDetailsOrPermissionPage) {
                    BlockerService.isXakameSettingsBlocked = true

                    if (!MainActivity.canShowOverlay()) return
                    MainActivity.markOverlayShowing()

                    // Show Strict Protection Overlay for Xakame Settings directly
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
                pkg == "com.samsung.android.lool" ||
                pkg == "com.samsung.android.settings" ||
                pkg == "com.samsung.accessibility" ||
                pkg == "com.transsion.phonemaster" ||
                pkg == "com.coloros.safecenter" ||
                pkg == "com.huawei.systemmanager" ||
                pkg == "com.iqoo.secure" ||
                pkg.contains("settings") ||
                pkg.contains("accessibility")
    }

    private fun isLauncherPackage(pkg: String): Boolean {
        return pkg.contains("launcher") ||
                pkg.contains("home") ||
                pkg.contains("dlauncher") ||
                pkg == "com.google.android.apps.nexuslauncher" ||
                pkg == "com.android.launcher3" ||
                pkg == "com.sec.android.app.launcher" ||
                pkg == "com.miui.home" ||
                pkg == "com.transsion.hilauncher" ||
                pkg == "com.transsion.XOSLauncher" ||
                pkg == "com.oppo.launcher" ||
                pkg == "com.huawei.android.launcher"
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
