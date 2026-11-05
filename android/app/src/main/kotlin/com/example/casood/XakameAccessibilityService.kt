package com.example.casood

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Ultra-Surgical Accessibility Service for 0ms event-driven interception:
 * 1. Home Screen Long-Press shortcut popup on Xakame.
 * 2. Uninstaller confirmation dialogs for Xakame.
 * 3. ULTRA-SURGICAL Settings Guard: Intercepts ONLY Xakame's specific App Info / Permission / Overlay
 *    screens (Settings -> Apps -> Xakame, Appear on top for Xakame).
 *    Display, Wi-Fi, Sound, and other apps' settings are 100% freely accessible.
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
            notificationTimeout = 50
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

        // Only enforce when Xakame is in an Active Enforcement State
        if (!BlockerService.isEnforcementActive(applicationContext)) {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        val isLauncher = isLauncherPackage(pkg)
        val isInstaller = isInstallerPackage(pkg)
        val isSettings = isSettingsPackage(pkg)

        if (!isLauncher && !isInstaller && !isSettings) {
            BlockerService.isXakameSettingsBlocked = false
            return
        }

        val rootNode = rootInActiveWindow ?: event.source ?: return
        try {
            val texts = mutableListOf<String>()
            collectNodeTexts(rootNode, texts)
            val fullText = texts.joinToString(" ").lowercase()

            // ── Condition 1: Home Screen Long-Press Shortcut Popup ──
            if (isLauncher) {
                val hasXakame = fullText.contains("xakame") || fullText.contains("casood")
                val hasDangerousAction = fullText.contains("uninstall") ||
                        fullText.contains("app info") ||
                        fullText.contains("remove") ||
                        fullText.contains("tirtir") ||
                        fullText.contains("tirtirid") ||
                        fullText.contains("kala bax")

                if (hasXakame && hasDangerousAction) {
                    performGlobalAction(GLOBAL_ACTION_BACK)
                    triggerStrictOverlay(isSettings = false)
                    return
                }
            }

            // ── Condition 2: Package Installer Uninstaller Confirmation Dialog ──
            if (isInstaller) {
                val hasXakame = fullText.contains("xakame") ||
                        fullText.contains("casood") ||
                        fullText.contains("com.example.casood")

                if (hasXakame || fullText.contains("uninstall") || fullText.contains("tirtir")) {
                    performGlobalAction(GLOBAL_ACTION_BACK)

                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(homeIntent)

                    triggerStrictOverlay(isSettings = false)
                    return
                }
            }

            // ── Condition 3: ULTRA-SURGICAL Xakame-Only Settings Guard ──
            if (isSettings) {
                // Must be specifically for Xakame
                val hasXakame = fullText.contains("xakame") ||
                        fullText.contains("casood") ||
                        fullText.contains("com.example.casood")

                // Must be an App Info page or a Permission / Overlay / Usage Access detail page
                val isAppDetailsOrPermissionPage = fullText.contains("force stop") ||
                        fullText.contains("xoog ku jooji") ||
                        fullText.contains("appear on top") ||
                        fullText.contains("display over other apps") ||
                        fullText.contains("muuji dusha sare") ||
                        fullText.contains("allow display over other apps") ||
                        fullText.contains("permit usage access") ||
                        fullText.contains("usage access") ||
                        fullText.contains("xogta isticmaalka")

                if (hasXakame && isAppDetailsOrPermissionPage) {
                    BlockerService.isXakameSettingsBlocked = true

                    // 1. Instantly dismiss the screen
                    performGlobalAction(GLOBAL_ACTION_BACK)

                    // 2. Collapse to Home Screen
                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(homeIntent)

                    // 3. Show Strict Protection Overlay for Xakame Settings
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

    private fun isLauncherPackage(pkg: String): Boolean {
        return pkg.contains("launcher") ||
                pkg.contains("home") ||
                pkg.contains("quickstep") ||
                pkg == "com.sec.android.app.launcher" ||
                pkg == "com.google.android.apps.nexuslauncher" ||
                pkg == "com.miui.home" ||
                pkg == "com.oppo.launcher" ||
                pkg == "com.oneplus.launcher" ||
                pkg == "com.huawei.android.launcher" ||
                pkg == "com.transsion.hilauncher" ||
                pkg == "com.transsion.xoslauncher"
    }

    private fun isInstallerPackage(pkg: String): Boolean {
        return pkg.contains("packageinstaller") ||
                pkg.contains("uninstall") ||
                pkg == "com.google.android.packageinstaller" ||
                pkg == "com.android.packageinstaller" ||
                pkg == "com.samsung.android.packageinstaller"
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
}
