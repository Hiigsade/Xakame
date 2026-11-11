package com.example.casood

import android.content.ComponentName
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Calendar

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.casood.blocker"
    private var methodChannel: MethodChannel? = null
    private var soundPool: SoundPool? = null
    private var clickSoundId: Int = 0
    private var successSoundId: Int = 0

    private fun initSounds() {
        try {
            val audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val pool = SoundPool.Builder()
                .setMaxStreams(4)
                .setAudioAttributes(audioAttributes)
                .build()
            soundPool = pool
            clickSoundId = pool.load(this, R.raw.click, 1)
            successSoundId = pool.load(this, R.raw.success, 1)
        } catch (_: Exception) {}
    }

    companion object {
        @Volatile var isMainActivityResumed = false
        @Volatile var isOverlayVisible = false
        @Volatile var isOverlayShowing = false
        @Volatile var lastOverlayLaunchTime = 0L
        @Volatile var lastOverlayDismissTime = 0L
        @Volatile var isProcessingLockIntent = false
        @Volatile var isLockIntentActive = false

        fun canShowOverlay(): Boolean {
            val now = System.currentTimeMillis()
            // Fail-safe: only auto-reset if overlay was marked showing but MainActivity is NOT resumed
            // and more than 4000ms have elapsed (or it's stale while activity is completely dead).
            if (isOverlayShowing && !isMainActivityResumed && (now - lastOverlayLaunchTime > 4000L)) {
                dismissOverlay()
            }
            if (isOverlayShowing) return false
            // Respect 1-second cooldown after either launch or dismissal to prevent immediate re-trigger
            if (now - lastOverlayLaunchTime < 1000L) return false
            if (now - lastOverlayDismissTime < 1000L) return false
            return true
        }

        fun markOverlayShowing() {
            isOverlayShowing = true
            isOverlayVisible = true
            lastOverlayLaunchTime = System.currentTimeMillis()
        }

        fun dismissOverlay() {
            isOverlayShowing = false
            isOverlayVisible = false
            isProcessingLockIntent = false
            isLockIntentActive = false
            lastOverlayDismissTime = System.currentTimeMillis()
        }
    }

    override fun onStart() {
        super.onStart()
        val now = System.currentTimeMillis()
        // Fail-safe: if user opens Xakame normally from launcher, dismiss any stuck overlay
        // but do NOT dismiss if a lock intent was triggered recently (<1500ms) or is currently processing
        if (!isProcessingLockIntent && !isLockIntentActive && (now - lastOverlayLaunchTime > 1500L)) {
            dismissOverlay()
        }
    }

    override fun onResume() {
        super.onResume()
        isMainActivityResumed = true
        val now = System.currentTimeMillis()
        // Fail-safe: if user is resuming Xakame normally, ensure overlay flags are reset,
        // but NEVER destroy an overlay launched recently or currently processing
        if (!isProcessingLockIntent && !isLockIntentActive && (now - lastOverlayLaunchTime > 1500L)) {
            dismissOverlay()
        }
    }

    override fun onPause() {
        super.onPause()
        isMainActivityResumed = false
    }

    override fun onStop() {
        super.onStop()
        val now = System.currentTimeMillis()
        // Fix C3: When AccessibilityService fires GLOBAL_ACTION_HOME right before/during launching
        // the overlay, onStop() must NOT destroy an overlay that was just launched (< 1500ms ago)
        // or is currently processing/active!
        if (!isProcessingLockIntent && !isLockIntentActive && (now - lastOverlayLaunchTime > 1500L)) {
            dismissOverlay()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSounds()
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "playClickSound" -> {
                    try {
                        if (clickSoundId != 0) {
                            soundPool?.play(clickSoundId, 0.75f, 0.75f, 1, 0, 1.0f)
                        }
                    } catch (_: Exception) {}
                    result.success(null)
                }
                "playSuccessSound" -> {
                    try {
                        if (successSoundId != 0) {
                            soundPool?.play(successSoundId, 0.85f, 0.85f, 1, 0, 1.0f)
                        }
                    } catch (_: Exception) {}
                    result.success(null)
                }
                "setOverlayVisible" -> {
                    val visible = call.argument<Boolean>("visible") ?: false
                    if (visible) {
                        markOverlayShowing()
                    } else {
                        dismissOverlay()
                    }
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
                "stopMonitoring" -> {
                    val serviceIntent = Intent(this, BlockerService::class.java)
                    stopService(serviceIntent)
                    result.success(null)
                }
                "goToHome" -> {
                    dismissOverlay()
                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(homeIntent)
                    result.success(null)
                }
                "sendToBack" -> {
                    dismissOverlay()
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
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    val bypassIntent = Intent(this, BlockerService::class.java).apply {
                        action = "ALLOW_SETTINGS_TEMPORARILY"
                        putExtra("seconds", 60)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(bypassIntent)
                    } else {
                        startService(bypassIntent)
                    }

                    // Try to deep-link directly into installed/downloaded accessibility services
                    // across common OEMs (Samsung, Xiaomi, Tecno/Infinix, Pixel, etc.)
                    var opened = false
                    val targetServiceComponent = ComponentName(this, XakameAccessibilityService::class.java).flattenToString()

                    val intentCandidates = listOf(
                        // Direct Service Detail on modern Android
                        Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            putExtra(":settings:fragment_args_key", targetServiceComponent)
                            putExtra("extra_fragment_arg_key", targetServiceComponent)
                        },
                        // Samsung Installed Services
                        Intent().apply {
                            component = ComponentName("com.android.settings", "com.android.settings.accessibility.InstalledServicesActivity")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        },
                        // Xiaomi/MIUI Downloaded Services
                        Intent().apply {
                            component = ComponentName("com.android.settings", "com.android.settings.Settings\$AccessibilityInstalledServiceActivity")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        },
                        // Standard root accessibility screen
                        Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    )

                    for (candidate in intentCandidates) {
                        try {
                            startActivity(candidate)
                            opened = true
                            break
                        } catch (_: Exception) {}
                    }

                    if (!opened) {
                        try {
                            val fallback = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(fallback)
                        } catch (_: Exception) {}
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
                "getAppsMetadata" -> {
                    val packages = call.argument<List<String>>("packages") ?: emptyList()
                    val pm = packageManager
                    CoroutineScope(Dispatchers.IO).launch {
                        val resultMap = mutableMapOf<String, Map<String, Any?>>()
                        for (pkg in packages) {
                            try {
                                val appInfo = pm.getApplicationInfo(pkg, 0)
                                val label = pm.getApplicationLabel(appInfo).toString()
                                val drawable = pm.getApplicationIcon(appInfo)
                                val bitmap = if (drawable is android.graphics.drawable.BitmapDrawable) {
                                    drawable.bitmap
                                } else {
                                    val bmp = android.graphics.Bitmap.createBitmap(
                                        drawable.intrinsicWidth.coerceAtLeast(1),
                                        drawable.intrinsicHeight.coerceAtLeast(1),
                                        android.graphics.Bitmap.Config.ARGB_8888
                                    )
                                    val canvas = android.graphics.Canvas(bmp)
                                    drawable.setBounds(0, 0, canvas.width, canvas.height)
                                    drawable.draw(canvas)
                                    bmp
                                }
                                val stream = java.io.ByteArrayOutputStream()
                                val scaled = if (bitmap.width > 96 || bitmap.height > 96) {
                                    android.graphics.Bitmap.createScaledBitmap(bitmap, 72, 72, true)
                                } else {
                                    bitmap
                                }
                                scaled.compress(android.graphics.Bitmap.CompressFormat.PNG, 85, stream)
                                resultMap[pkg] = mapOf(
                                    "name" to label,
                                    "icon" to stream.toByteArray()
                                )
                            } catch (_: Exception) {
                                resultMap[pkg] = mapOf(
                                    "name" to getCleanAppLabel(pkg),
                                    "icon" to null
                                )
                            }
                        }
                        withContext(Dispatchers.Main) {
                            result.success(resultMap)
                        }
                    }
                }
                "getExactDeviceUsageStats" -> {
                    var startMs = (call.argument<Number>("startTime"))?.toLong() ?: 0L
                    val endMs = (call.argument<Number>("endTime"))?.toLong() ?: System.currentTimeMillis()
                    if (startMs <= 0L) {
                        val cal = Calendar.getInstance().apply {
                            set(Calendar.HOUR_OF_DAY, 0)
                            set(Calendar.MINUTE, 0)
                            set(Calendar.SECOND, 0)
                            set(Calendar.MILLISECOND, 0)
                        }
                        startMs = cal.timeInMillis
                    }
                    val usm = getSystemService(Context.USAGE_STATS_SERVICE) as android.app.usage.UsageStatsManager

                    CoroutineScope(Dispatchers.IO).launch {
                        try {
                            val stats = UsageCalculator.calculateAllUsage(usm, startMs, endMs)
                            val resultMap = mutableMapOf<String, Long>()
                            for ((pkg, timeMs) in stats) {
                                if (pkg.isNotEmpty() && timeMs > 0L) {
                                    resultMap[pkg] = timeMs
                                }
                            }
                            withContext(Dispatchers.Main) {
                                result.success(resultMap)
                            }
                        } catch (e: Exception) {
                            withContext(Dispatchers.Main) {
                                result.error("STATS_ERROR", e.localizedMessage, null)
                            }
                        }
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

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val showHardLock = intent.getBooleanExtra("showHardLock", false)
        val showFrictionBreath = intent.getBooleanExtra("showFrictionBreath", false)
        val showIntercept = intent.getBooleanExtra("showIntercept", false)
        val blockedPackage = intent.getStringExtra("blockedPackage") ?: ""
        val todayUsageMs = intent.getLongExtra("todayUsageMs", 0L)
        val isSettingsBlocked = intent.getBooleanExtra("isSettingsBlocked", false)
        val isUninstallBlocked = intent.getBooleanExtra("isUninstallBlocked", false)

        // CRITICAL: Immediately clear these intent extras so that reopening or resuming MainActivity does not re-trigger!
        intent.removeExtra("showHardLock")
        intent.removeExtra("showFrictionBreath")
        intent.removeExtra("showIntercept")
        intent.removeExtra("blockedPackage")
        intent.removeExtra("todayUsageMs")
        intent.removeExtra("isSettingsBlocked")
        intent.removeExtra("isUninstallBlocked")

        // EXPLICIT EXEMPTION: Never trigger lock for Xakame itself
        val lowerPkg = blockedPackage.lowercase()
        if (lowerPkg == packageName.lowercase() || lowerPkg == "com.example.casood" ||
            (lowerPkg.isEmpty() && !isSettingsBlocked && !isUninstallBlocked)) {
            dismissOverlay()
            return
        }

        if (showHardLock || showFrictionBreath || showIntercept) {
            isProcessingLockIntent = true
            isLockIntentActive = true
            markOverlayShowing()

            val sendAction = Runnable {
                try {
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
                } finally {
                    isProcessingLockIntent = false
                }
            }

            if (methodChannel != null) {
                android.os.Handler(android.os.Looper.getMainLooper()).post(sendAction)
            } else {
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(sendAction, 200)
            }
        } else {
            // Normal launch: force dismiss overlay state
            dismissOverlay()
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        if (XakameAccessibilityService.isRunning) return true
        val expectedComponentName = ComponentName(this, XakameAccessibilityService::class.java)
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val colonSplitter = android.text.TextUtils.SimpleStringSplitter(':')
        colonSplitter.setString(enabledServices)
        while (colonSplitter.hasNext()) {
            val componentNameString = colonSplitter.next()
            val enabledComponent = ComponentName.unflattenFromString(componentNameString)
            if (enabledComponent != null && enabledComponent == expectedComponentName) {
                return true
            }
        }
        return false
    }

    private fun getCleanAppLabel(packageName: String): String {
        return try {
            val appInfo = packageManager.getApplicationInfo(packageName, 0)
            packageManager.getApplicationLabel(appInfo).toString()
        } catch (_: Exception) {
            when {
                packageName.contains("instagram") -> "Instagram"
                packageName.contains("musically") || packageName.contains("trill") -> "TikTok"
                packageName.contains("youtube") -> "YouTube"
                packageName.contains("whatsapp") -> "WhatsApp"
                packageName.contains("facebook") -> "Facebook"
                packageName.contains("snapchat") -> "Snapchat"
                packageName.contains("twitter") || packageName.contains(".x.") -> "X"
                packageName.contains("telegram") -> "Telegram"
                packageName.contains("pesam") -> "eFootball"
                packageName.contains("chrome") -> "Chrome"
                else -> {
                    val parts = packageName.split('.')
                    if (parts.size >= 2) {
                        val main = if (parts[0] in listOf("com", "org", "net", "jp", "io") && parts.size >= 3) {
                            if (parts[1] !in listOf("android", "google")) parts[1] else parts[2]
                        } else {
                            parts.last()
                        }
                        main.replaceFirstChar { it.uppercase() }
                    } else {
                        packageName.replaceFirstChar { it.uppercase() }
                    }
                }
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            soundPool?.release()
            soundPool = null
        } catch (_: Exception) {}
    }
}
