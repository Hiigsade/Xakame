package com.example.casood

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.casood.blocker"
    private var methodChannel: MethodChannel? = null

    companion object {
        @Volatile var isMainActivityResumed = false
        @Volatile var isOverlayVisible = false
    }

    override fun onResume() {
        super.onResume()
        isMainActivityResumed = true
    }

    override fun onPause() {
        super.onPause()
        isMainActivityResumed = false
        isOverlayVisible = false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setOverlayVisible" -> {
                    val visible = call.argument<Boolean>("visible") ?: false
                    isOverlayVisible = visible
                    result.success(null)
                }
                "bringToFront" -> {
                    val intent = Intent(this, MainActivity::class.java)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                    startActivity(intent)
                    result.success(null)
                }
                "startMonitoring" -> {
                    val packages = call.argument<List<String>>("packages")
                    val budgetMinutes = call.argument<Int>("budgetMinutes") ?: 45
                    val frictionMinutes = call.argument<Int>("frictionMinutes") ?: 15
                    val appLimits = call.argument<Map<String, Int>>("appLimits")

                    val limitsBundle = android.os.Bundle()
                    appLimits?.forEach { (pkg, limit) ->
                        limitsBundle.putInt(pkg, limit)
                    }

                    val isFocusActive = call.argument<Boolean>("isFocusActive") ?: false
                    val focusEndTimeMs = (call.argument<Number>("focusEndTimeMs"))?.toLong() ?: 0L

                    val serviceIntent = Intent(this, BlockerService::class.java).apply {
                        putStringArrayListExtra("packages", packages?.let { ArrayList(it) } ?: ArrayList())
                        putExtra("budgetMinutes", budgetMinutes)
                        putExtra("frictionMinutes", frictionMinutes)
                        putExtra("appLimitsBundle", limitsBundle)
                        putExtra("isFocusActive", isFocusActive)
                        putExtra("focusEndTimeMs", focusEndTimeMs)
                    }
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                }
                "grantEmergencyPass" -> {
                    val pkg = call.argument<String>("package") ?: ""
                    val minutes = call.argument<Int>("minutes") ?: 10
                    val serviceIntent = Intent(this, BlockerService::class.java).apply {
                        action = "GRANT_EMERGENCY_PASS"
                        putExtra("package", pkg)
                        putExtra("minutes", minutes)
                    }
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                }
                "resetFrictionBreath" -> {
                    val serviceIntent = Intent(this, BlockerService::class.java).apply {
                        action = "RESET_FRICTION"
                    }
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                }
                "allowSettingsTemporarily" -> {
                    val seconds = call.argument<Int>("seconds") ?: 60
                    val serviceIntent = Intent(this, BlockerService::class.java).apply {
                        action = "ALLOW_SETTINGS_TEMPORARILY"
                        putExtra("seconds", seconds)
                    }
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                }
                "updateFocusState" -> {
                    val isFocusActive = call.argument<Boolean>("isFocusActive") ?: false
                    val focusEndTimeMs = (call.argument<Number>("focusEndTimeMs"))?.toLong() ?: 0L
                    val serviceIntent = Intent(this, BlockerService::class.java).apply {
                        action = "UPDATE_FOCUS_STATE"
                        putExtra("isFocusActive", isFocusActive)
                        putExtra("focusEndTimeMs", focusEndTimeMs)
                    }
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                }
                "isUninstallProtectionEnabled" -> {
                    val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                    val adminComponent = ComponentName(this, XakameDeviceAdminReceiver::class.java)
                    val isActive = dpm.isAdminActive(adminComponent)
                    result.success(isActive)
                }
                "toggleUninstallProtection" -> {
                    val enable = call.argument<Boolean>("enable") ?: true
                    val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                    val adminComponent = ComponentName(this, XakameDeviceAdminReceiver::class.java)

                    if (enable) {
                        // Allow Settings for 60s so user can confirm system Device Admin prompt
                        val bypassIntent = Intent(this, BlockerService::class.java).apply {
                            action = "ALLOW_SETTINGS_TEMPORARILY"
                            putExtra("seconds", 60)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(bypassIntent)
                        } else {
                            startService(bypassIntent)
                        }

                        val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                            putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent)
                            putExtra(
                                DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                                "Kani wuxuu ka hortagayaa in aad si fudud u tirtirto Xakame marka aad gaadho xadkaaga."
                            )
                        }
                        startActivity(intent)
                        result.success(true)
                    } else {
                        val isEnforcementActive = call.argument<Boolean>("isEnforcementActive") ?: false
                        if (isEnforcementActive) {
                            result.error("BLOCKED", "Ma damin kartid ilaalinta inta xadkaagu xiran yahay!", null)
                        } else {
                            try {
                                dpm.removeActiveAdmin(adminComponent)
                                result.success(false)
                            } catch (e: Exception) {
                                result.error("REMOVE_FAILED", e.localizedMessage, null)
                            }
                        }
                    }
                }
                "stopMonitoring" -> {
                    val serviceIntent = Intent(this, BlockerService::class.java)
                    stopService(serviceIntent)
                    result.success(null)
                }
                "goToHome" -> {
                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(homeIntent)
                    result.success(null)
                }
                "sendToBack" -> {
                    val pkg = call.argument<String>("package")
                    val moved = moveTaskToBack(true)
                    if (!moved && !pkg.isNullOrEmpty()) {
                        try {
                            val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
                            if (launchIntent != null) {
                                startActivity(launchIntent)
                            }
                        } catch (e: Exception) {
                            // ignore
                        }
                    }
                    result.success(null)
                }
                "isIgnoringBatteryOptimizations" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    val isIgnoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        pm.isIgnoringBatteryOptimizations(packageName)
                    } else {
                        true
                    }
                    result.success(isIgnoring)
                }
                "requestIgnoreBatteryOptimizations" -> {
                    val bypassIntent = Intent(this, BlockerService::class.java).apply {
                        action = "ALLOW_SETTINGS_TEMPORARILY"
                        putExtra("seconds", 60)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(bypassIntent)
                    } else {
                        startService(bypassIntent)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                            try {
                                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                            } catch (e: Exception) {
                                try {
                                    val fallbackIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                                    startActivity(fallbackIntent)
                                } catch (e2: Exception) {}
                            }
                        }
                    }
                    result.success(null)
                }
                "openAutoStartSettings" -> {
                    val bypassIntent = Intent(this, BlockerService::class.java).apply {
                        action = "ALLOW_SETTINGS_TEMPORARILY"
                        putExtra("seconds", 60)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(bypassIntent)
                    } else {
                        startService(bypassIntent)
                    }
                    var opened = false
                    val manufacturer = Build.MANUFACTURER.lowercase()
                    val intents = mutableListOf<Intent>()

                    when {
                        manufacturer.contains("xiaomi") || manufacturer.contains("redmi") -> {
                            intents.add(Intent().setComponent(ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity")))
                        }
                        manufacturer.contains("transsion") || manufacturer.contains("tecno") || manufacturer.contains("infinix") || manufacturer.contains("itel") -> {
                            intents.add(Intent().setComponent(ComponentName("com.transsion.phonemaster", "com.transsion.phonemaster.AutoStartManagementActivity")))
                            intents.add(Intent().setComponent(ComponentName("com.transsion.phonemaster", "com.cyin.himgr.autostart.AutoStartActivity")))
                        }
                        manufacturer.contains("samsung") -> {
                            intents.add(Intent().setComponent(ComponentName("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity")))
                            intents.add(Intent().setComponent(ComponentName("com.samsung.android.lool", "com.samsung.android.sm.ui.battery.BatteryActivity")))
                        }
                        manufacturer.contains("huawei") || manufacturer.contains("honor") -> {
                            intents.add(Intent().setComponent(ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity")))
                            intents.add(Intent().setComponent(ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity")))
                        }
                        manufacturer.contains("oppo") || manufacturer.contains("realme") -> {
                            intents.add(Intent().setComponent(ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity")))
                            intents.add(Intent().setComponent(ComponentName("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity")))
                        }
                        manufacturer.contains("vivo") -> {
                            intents.add(Intent().setComponent(ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity")))
                            intents.add(Intent().setComponent(ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity")))
                        }
                    }

                    for (intent in intents) {
                        try {
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            opened = true
                            break
                        } catch (e: Exception) {}
                    }

                    if (!opened) {
                        try {
                            val appDetailsIntent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(appDetailsIntent)
                        } catch (e: Exception) {}
                    }
                    result.success(null)
                }
                "getExactDeviceUsageStats" -> {
                    val startMs = (call.argument<Number>("startTime"))?.toLong() ?: 0L
                    val endMs = (call.argument<Number>("endTime"))?.toLong() ?: System.currentTimeMillis()
                    val usm = getSystemService(Context.USAGE_STATS_SERVICE) as android.app.usage.UsageStatsManager

                    try {
                        val stats = UsageCalculator.calculateAllUsage(usm, startMs, endMs)
                        val resultMap = mutableMapOf<String, Long>()
                        for ((pkg, timeMs) in stats) {
                            if (pkg.isNotEmpty() && timeMs > 0L) {
                                resultMap[pkg] = timeMs
                            }
                        }
                        result.success(resultMap)
                    } catch (e: Exception) {
                        result.error("STATS_ERROR", e.localizedMessage, null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent) {
        val showHardLock = intent.getBooleanExtra("showHardLock", false)
        val showFrictionBreath = intent.getBooleanExtra("showFrictionBreath", false)
        val showIntercept = intent.getBooleanExtra("showIntercept", false)
        val blockedPackage = intent.getStringExtra("blockedPackage") ?: ""
        val todayUsageMs = intent.getLongExtra("todayUsageMs", 0L)
        val isSettingsBlocked = intent.getBooleanExtra("isSettingsBlocked", false)
        val isUninstallBlocked = intent.getBooleanExtra("isUninstallBlocked", false)

        if (showHardLock || showFrictionBreath || showIntercept) {
            isOverlayVisible = true
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                if (showFrictionBreath) {
                    methodChannel?.invokeMethod("showFrictionBreath", mapOf(
                        "package" to blockedPackage
                    ))
                } else {
                    methodChannel?.invokeMethod("showHardLock", mapOf(
                        "package" to blockedPackage,
                        "todayUsageMs" to todayUsageMs,
                        "isSettingsBlocked" to isSettingsBlocked,
                        "isUninstallBlocked" to isUninstallBlocked
                    ))
                }
            }, 500)
        }
    }
}
