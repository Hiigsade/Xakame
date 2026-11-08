package com.example.casood

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import java.util.Calendar

class BlockerService : Service() {
    companion object {
        @Volatile var isEnforcementStateActive = false
        @Volatile var isXakameSettingsBlocked = false
        @Volatile var isXakameUninstallBlocked = false

        // Thread-safe cached configuration & live metrics for instant 0ms access
        @Volatile var blockedPackagesSet: Set<String> = emptySet()
        @Volatile var emergencyPassesMap: Map<String, Long> = emptyMap()
        @Volatile var appSpecificLimitsMap: Map<String, Long> = emptyMap()
        @Volatile var todayUsageSecondsCache: Map<String, Long> = emptyMap()
        @Volatile var dailyBudgetMillisCached: Long = 45 * 60 * 1000L
        @Volatile var isFocusActiveCached: Boolean = false
        @Volatile var focusEndTimeMsCached: Long = 0L

        val TIKTOK_PACKAGES = setOf(
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "com.zhiliaoapp.musically.go"
        )

        fun isTikTokPackage(pkg: String?): Boolean {
            if (pkg == null) return false
            val lower = pkg.lowercase()
            return TIKTOK_PACKAGES.contains(lower) ||
                    lower.contains("musically") ||
                    lower.contains("trill") ||
                    lower == "tiktok"
        }

        fun getEffectiveLimitMs(pkg: String): Long {
            val lower = pkg.lowercase()
            val direct = appSpecificLimitsMap[lower] ?: appSpecificLimitsMap[pkg]
            if (direct != null) return direct

            if (isTikTokPackage(lower)) {
                for (v in TIKTOK_PACKAGES) {
                    val vLimit = appSpecificLimitsMap[v]
                    if (vLimit != null) return vLimit
                }
            }
            return dailyBudgetMillisCached
        }

        fun getEffectiveUsageSec(pkg: String): Long {
            val lower = pkg.lowercase()
            var used = todayUsageSecondsCache[lower] ?: todayUsageSecondsCache[pkg] ?: 0L
            if (isTikTokPackage(lower)) {
                for (v in TIKTOK_PACKAGES) {
                    val vUsed = todayUsageSecondsCache[v] ?: 0L
                    if (vUsed > used) used = vUsed
                }
            }
            return used
        }

        fun isEnforcementActive(context: Context): Boolean {
            if (isEnforcementStateActive) return true
            val prefs = context.getSharedPreferences("xakame_blocker_prefs", Context.MODE_PRIVATE)
            val isFocus = prefs.getBoolean("is_focus_active", false)
            val focusEnd = prefs.getLong("focus_end_time_ms", 0L)
            val now = System.currentTimeMillis()
            if (isFocus && (focusEnd <= 0L || now < focusEnd)) return true
            if (prefs.getBoolean("is_any_limit_exceeded", false)) return true

            // Fast check across all blocked packages
            val blocked = blockedPackagesSet.ifEmpty {
                prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
            }
            for (p in blocked) {
                val lim = getEffectiveLimitMs(p) / 1000L
                val used = getEffectiveUsageSec(p)
                if (lim > 0 && used >= lim) {
                    return true
                }
            }
            return false
        }

        fun isPackageBlockedAndLimitReached(pkg: String, context: Context): Boolean {
            val lowerPkg = pkg.lowercase()
            // NEVER block Xakame itself
            if (lowerPkg == context.packageName.lowercase() || lowerPkg == "com.example.casood") {
                return false
            }
            val blocked = if (blockedPackagesSet.isNotEmpty()) {
                blockedPackagesSet
            } else {
                val prefs = context.getSharedPreferences("xakame_blocker_prefs", Context.MODE_PRIVATE)
                val set = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
                blockedPackagesSet = set
                set
            }

            val isTargetBlocked = blocked.any { it.equals(lowerPkg, ignoreCase = true) } ||
                    (isTikTokPackage(lowerPkg) && blocked.any { isTikTokPackage(it) })
            if (!isTargetBlocked) return false

            val now = System.currentTimeMillis()

            val passExpiry = if (isTikTokPackage(lowerPkg)) {
                var maxPass = emergencyPassesMap[lowerPkg] ?: 0L
                for (v in TIKTOK_PACKAGES) {
                    val p = emergencyPassesMap[v] ?: 0L
                    if (p > maxPass) maxPass = p
                }
                maxPass
            } else {
                emergencyPassesMap[lowerPkg] ?: emergencyPassesMap[pkg] ?: 0L
            }
            if (now < passExpiry) return false

            val isFocus = isFocusActiveCached && (focusEndTimeMsCached <= 0L || now < focusEndTimeMsCached)
            if (isFocus) return true

            val limitMs = getEffectiveLimitMs(lowerPkg)
            val limitSec = limitMs / 1000L
            var usedSec = getEffectiveUsageSec(lowerPkg)

            if (limitSec > 0 && usedSec >= limitSec) {
                return true
            }

            // On-demand live check from UsageStatsManager if cache not yet populated
            if (limitSec > 0 && usedSec < limitSec) {
                try {
                    val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
                    if (usm != null) {
                        val cal = Calendar.getInstance().apply {
                            set(Calendar.HOUR_OF_DAY, 0)
                            set(Calendar.MINUTE, 0)
                            set(Calendar.SECOND, 0)
                            set(Calendar.MILLISECOND, 0)
                        }
                        val startToday = cal.timeInMillis
                        val nowMs = System.currentTimeMillis()
                        val dailyList = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startToday, nowMs)
                        var maxMs = 0L
                        val isTikTok = isTikTokPackage(lowerPkg)
                        if (dailyList != null) {
                            for (stat in dailyList) {
                                val sPkg = stat.packageName ?: continue
                                if (sPkg.equals(lowerPkg, ignoreCase = true) || (isTikTok && isTikTokPackage(sPkg))) {
                                    if (stat.totalTimeInForeground > maxMs) {
                                        maxMs = stat.totalTimeInForeground
                                    }
                                }
                            }
                        }
                        val liveSec = maxMs / 1000L
                        if (liveSec > usedSec) {
                            usedSec = liveSec
                            val updated = todayUsageSecondsCache.toMutableMap()
                            updated[lowerPkg] = liveSec
                            if (isTikTok) {
                                for (v in TIKTOK_PACKAGES) {
                                    updated[v] = liveSec
                                }
                            }
                            todayUsageSecondsCache = updated
                        }
                    }
                } catch (_: Exception) {}
            }

            if (limitSec > 0 && usedSec >= limitSec) {
                return true
            }

            // Fallback check from SharedPreferences if cache not yet populated
            val prefs = context.getSharedPreferences("xakame_blocker_prefs", Context.MODE_PRIVATE)
            val prefsFocus = prefs.getBoolean("is_focus_active", false)
            val prefsFocusEnd = prefs.getLong("focus_end_time_ms", 0L)
            if (prefsFocus && (prefsFocusEnd <= 0L || now < prefsFocusEnd)) {
                return true
            }
            if (prefs.getBoolean("is_any_limit_exceeded", false)) {
                return usedSec >= limitSec
            }

            return false
        }

        fun getPackageUsageMs(pkg: String, context: Context): Long {
            return getEffectiveUsageSec(pkg) * 1000L
        }
    }

    @Volatile private var isFastCheckScheduled = false
    // Dedicated background thread for monitoring loop to eliminate main thread lag & UI stutter
    private var monitoringThread: HandlerThread? = null
    private var monitoringHandler: Handler? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    private lateinit var usageStatsManager: UsageStatsManager
    private lateinit var powerManager: PowerManager
    private lateinit var prefs: SharedPreferences

    // In-memory cached configuration (avoids reading SharedPreferences on every 1-second tick)
    private var blockedPackages = listOf<String>()
    private var dailyBudgetMillis = 45 * 60 * 1000L      // 45 minutes default
    private var frictionIntervalMillis = 10 * 60 * 1000L // 10 minutes default
    private val appSpecificLimits = mutableMapOf<String, Long>()

    // Temporary emergency unlock passes (package -> expiry timestamp)
    private val emergencyPassUntil = mutableMapOf<String, Long>()

    // Continuous session tracking for 15-minute Friction Breath
    private var currentSessionPackage: String? = null
    private var currentSessionStartTime = 0L
    private var frictionTriggeredForSession = false

    // Focus Session enforcement state
    private var isFocusActive = false
    private var focusEndTimeMs = 0L

    // Temporary Settings Bypass (System.currentTimeMillis() + 60_000)
    private var allowSettingsUntilTimestamp = 0L

    private var isScreenInteractive = true

    // ── PART 1: Persistent Foreground State Tracker ──
    private var currentForegroundPackage: String? = null
    private var currentForegroundClass: String? = null
    private var lastEventCheckTime: Long = 0L

    // ── PART 2: In-Memory Second-Accuracy Usage Tracker & Sync ──
    private val todayUsageSecondsMap = mutableMapOf<String, Long>()
    private var lastFullUsageSyncTime: Long = 0L
    private var lastOverlayLaunchTime: Long = 0L
    private val notified80Set = mutableSetOf<String>()
    private val notified100Set = mutableSetOf<String>()

    private val prefChangeListener = SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
        loadConfigFromPrefs(key)
    }

    // Dynamic screen receiver to pause polling completely when screen is off (saves 80%+ battery)
    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    monitoringHandler?.removeCallbacks(checkRunnable)
                    monitoringHandler?.removeCallbacks(fastCheckRunnable)
                    isFastCheckScheduled = false
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    isScreenInteractive = true
                    lastEventCheckTime = 0L
                    if (blockedPackages.isNotEmpty()) {
                        monitoringHandler?.removeCallbacks(checkRunnable)
                        monitoringHandler?.post(checkRunnable)
                    }
                }
            }
        }
    }

    // Dynamic receiver for midnight date transition, manual time shifts, and timezone changes
    private val dateChangeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            // Fresh local calendar day: clear yesterday's temporary passes, session state, and usage counters
            emergencyPassUntil.clear()
            emergencyPassesMap = emptyMap()
            currentSessionPackage = null
            currentSessionStartTime = 0L
            frictionTriggeredForSession = false
            allowSettingsUntilTimestamp = 0L
            todayUsageSecondsMap.clear()
            todayUsageSecondsCache = emptyMap()
            lastFullUsageSyncTime = 0L
            notified80Set.clear()
            notified100Set.clear()
            prefs.edit().putLong("allow_settings_until", 0L).commit()
            sendAlertNotification(
                id = 999,
                title = "Maalin Cusub & Xad Cusub 🌄",
                message = "Maalin cusub baa bilaabatay! Xad cusub ayaa kuu furmay, si xikmad leh u isticmaal."
            )

            monitoringHandler?.post {
                syncTodayUsageFromSystem(System.currentTimeMillis())
                if (blockedPackages.isNotEmpty() && isScreenInteractive) {
                    monitoringHandler?.removeCallbacks(checkRunnable)
                    monitoringHandler?.post(checkRunnable)
                }
            }
        }
    }

    private val fastCheckRunnable = object : Runnable {
        override fun run() {
            isFastCheckScheduled = false
            if (!isScreenInteractive) return
            val now = System.currentTimeMillis()
            val isFocusEnforced = isFocusActive && (focusEndTimeMs <= 0L || now < focusEndTimeMs)
            val isLimitEnforced = isAnyBlockedAppLimitExceeded()
            val isProtectionActive = isFocusEnforced || isLimitEnforced
            isEnforcementStateActive = isProtectionActive

            if (isProtectionActive && now >= allowSettingsUntilTimestamp) {
                try {
                    val events = usageStatsManager.queryEvents(now - 1500L, now)
                    val event = UsageEvents.Event()
                    var detectedUninstaller = false
                    var uninstallerPkg = "com.android.packageinstaller"
                    while (events.hasNextEvent()) {
                        events.getNextEvent(event)
                        if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                            event.eventType == 1 /* MOVE_TO_FOREGROUND */) {
                            if (isUninstallerApp(event.packageName, event.className)) {
                                detectedUninstaller = true
                                uninstallerPkg = event.packageName
                                break
                            }
                        }
                    }

                    if (detectedUninstaller && isXakameUninstallBlocked) {
                        if (MainActivity.canShowOverlay()) {
                            MainActivity.markOverlayShowing()
                            // Collapse uninstaller immediately to home screen before quick-tap
                            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                                addCategory(Intent.CATEGORY_HOME)
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(homeIntent)

                            launchHardLock(
                                blockedPkg = uninstallerPkg,
                                usageMs = 0L,
                                isSettings = true,
                                isUninstall = true
                            )
                        }
                    }
                } catch (_: Exception) {}
            }

            if (isProtectionActive && isScreenInteractive) {
                isFastCheckScheduled = true
                monitoringHandler?.postDelayed(this, 150L)
            }
        }
    }

    private val overlayWatchdogRunnable = object : Runnable {
        override fun run() {
            val now = System.currentTimeMillis()
            // Periodic Watchdog: check if overlay is marked showing when it shouldn't be
            if (MainActivity.isOverlayShowing) {
                // If overlay has been marked showing for > 2500ms, force dismiss
                if (now - MainActivity.lastOverlayLaunchTime > 2500L) {
                    MainActivity.dismissOverlay()
                }
            }
            // If current foreground is Xakame itself, force dismiss overlay and clear settings guard
            val fg = currentForegroundPackage
            if (fg != null && (fg == packageName || fg == "com.example.casood")) {
                MainActivity.dismissOverlay()
                isXakameSettingsBlocked = false
                isXakameUninstallBlocked = false
            }
            // If foreground is neither Settings nor Installer, reset guards
            if (fg != "com.android.settings" && fg != "com.google.android.settings" &&
                fg != "com.android.packageinstaller" && fg != "com.google.android.packageinstaller") {
                isXakameSettingsBlocked = false
                isXakameUninstallBlocked = false
            }
            monitoringHandler?.postDelayed(this, 1000L)
        }
    }

    private val checkRunnable = object : Runnable {
        override fun run() {
            if (!isScreenInteractive) return
            val nextDelay = checkForegroundApp()
            monitoringHandler?.postDelayed(this, nextDelay)
        }
    }

    override fun onCreate() {
        super.onCreate()
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        isScreenInteractive = powerManager.isInteractive

        // Launch dedicated background thread for monitoring loop
        monitoringThread = HandlerThread("XakameBlockerThread").apply { start() }
        monitoringHandler = Handler(monitoringThread!!.looper)

        prefs = getSharedPreferences("xakame_blocker_prefs", Context.MODE_PRIVATE)
        prefs.registerOnSharedPreferenceChangeListener(prefChangeListener)
        loadConfigFromPrefs(null)

        val screenFilter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        registerReceiver(screenReceiver, screenFilter)

        val dateFilter = IntentFilter().apply {
            addAction(Intent.ACTION_DATE_CHANGED)
            addAction(Intent.ACTION_TIME_CHANGED)
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
        }
        registerReceiver(dateChangeReceiver, dateFilter)

        createNotificationChannel()
        val notification = NotificationCompat.Builder(this, "blocker_channel")
            .setContentTitle("Xakame Focus Active")
            .setContentText("Ilaalinta waqtigaaga iyo foojignaantaada.")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .build()

        startForeground(1, notification)

        monitoringHandler?.post {
            syncTodayUsageFromSystem(System.currentTimeMillis())
            if (blockedPackages.isNotEmpty() && isScreenInteractive) {
                monitoringHandler?.removeCallbacks(checkRunnable)
                monitoringHandler?.post(checkRunnable)
            }
        }
        monitoringHandler?.post(overlayWatchdogRunnable)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        if (action == "STOP_SERVICE") {
            stopForeground(true)
            stopSelf()
            return START_NOT_STICKY
        }

        if (action == "GRANT_EMERGENCY_PASS") {
            val pkg = intent.getStringExtra("package")
            val minutes = intent.getIntExtra("minutes", 10)
            val expiry = System.currentTimeMillis() + (minutes * 60 * 1000L)
            if (!pkg.isNullOrEmpty()) {
                emergencyPassUntil[pkg] = expiry
                if (isTikTokPackage(pkg)) {
                    for (v in TIKTOK_PACKAGES) {
                        emergencyPassUntil[v] = expiry
                    }
                }
            } else {
                for (p in blockedPackages) {
                    emergencyPassUntil[p] = expiry
                }
            }
            currentSessionPackage?.let { emergencyPassUntil[it] = expiry }
            emergencyPassesMap = emergencyPassUntil.toMap()
            currentSessionStartTime = System.currentTimeMillis()
            frictionTriggeredForSession = false
            return START_STICKY
        }

        if (action == "RESET_FRICTION") {
            currentSessionStartTime = System.currentTimeMillis()
            frictionTriggeredForSession = false
            return START_STICKY
        }

        if (action == "ALLOW_SETTINGS_TEMPORARILY") {
            val seconds = intent.getIntExtra("seconds", 60)
            allowSettingsUntilTimestamp = System.currentTimeMillis() + (seconds * 1000L)
            prefs.edit().putLong("allow_settings_until", allowSettingsUntilTimestamp).commit()
            return START_STICKY
        }

        if (action == "UPDATE_FOCUS_STATE") {
            isFocusActive = intent.getBooleanExtra("isFocusActive", false)
            focusEndTimeMs = intent.getLongExtra("focusEndTimeMs", 0L)
            isFocusActiveCached = isFocusActive
            focusEndTimeMsCached = focusEndTimeMs
            prefs.edit()
                .putBoolean("is_focus_active", isFocusActive)
                .putLong("focus_end_time_ms", focusEndTimeMs)
                .commit()
            return START_STICKY
        }

        val packages = intent?.getStringArrayListExtra("packages")
        val budgetMinutes = intent?.getIntExtra("budgetMinutes", 45) ?: 45
        val frictionMinutes = intent?.getIntExtra("frictionMinutes", 10) ?: 10
        val limitsBundle = intent?.getBundleExtra("appLimitsBundle")

        dailyBudgetMillis = budgetMinutes * 60 * 1000L
        dailyBudgetMillisCached = dailyBudgetMillis
        frictionIntervalMillis = frictionMinutes * 60 * 1000L

        if (limitsBundle != null) {
            appSpecificLimits.clear()
            val limitsJson = org.json.JSONObject()
            for (key in limitsBundle.keySet()) {
                val mins = limitsBundle.getInt(key)
                val ms = mins * 60 * 1000L
                appSpecificLimits[key] = ms
                appSpecificLimits[key.lowercase()] = ms
                limitsJson.put(key, mins)

                if (isTikTokPackage(key)) {
                    for (variant in TIKTOK_PACKAGES) {
                        appSpecificLimits[variant] = ms
                        appSpecificLimits[variant.lowercase()] = ms
                        limitsJson.put(variant, mins)
                    }
                }
            }
            appSpecificLimitsMap = appSpecificLimits.toMap()
            prefs.edit().putString("app_specific_limits_json", limitsJson.toString()).commit()
        }

        var configChanged = false
        if (packages != null) {
            val expandedPackages = packages.toMutableList()
            if (packages.any { isTikTokPackage(it) }) {
                for (variant in TIKTOK_PACKAGES) {
                    if (!expandedPackages.contains(variant)) {
                        expandedPackages.add(variant)
                    }
                }
            }
            blockedPackages = expandedPackages
            blockedPackagesSet = expandedPackages.toSet()
            prefs.edit().putStringSet("blocked_packages", expandedPackages.toSet()).commit()
            configChanged = true
        }

        val editor = prefs.edit()
            .putInt("daily_budget_minutes", budgetMinutes)
            .putInt("friction_minutes", frictionMinutes)

        if (intent?.hasExtra("isFocusActive") == true) {
            isFocusActive = intent.getBooleanExtra("isFocusActive", false)
            focusEndTimeMs = intent.getLongExtra("focusEndTimeMs", 0L)
            isFocusActiveCached = isFocusActive
            focusEndTimeMsCached = focusEndTimeMs
            editor.putBoolean("is_focus_active", isFocusActive)
                .putLong("focus_end_time_ms", focusEndTimeMs)
        }
        editor.commit()

        monitoringHandler?.post {
            syncTodayUsageFromSystem(System.currentTimeMillis())

            val isFocusEnforced = isFocusActive && (focusEndTimeMs <= 0L || System.currentTimeMillis() < focusEndTimeMs)
            val isLimitEnforced = isAnyBlockedAppLimitExceeded()
            val isProtectionActive = isFocusEnforced || isLimitEnforced
            isEnforcementStateActive = isProtectionActive
            prefs.edit().putBoolean("is_any_limit_exceeded", isLimitEnforced).commit()

            // If a blocked package is currently in the foreground and its limit has been reached, lock immediately
            val fg = currentForegroundPackage
            if (fg != null && isPackageBlockedAndLimitReached(fg, applicationContext)) {
                if (!isOverlayVisible()) {
                    launchHardLock(
                        blockedPkg = fg,
                        usageMs = getPackageUsageMs(fg, applicationContext),
                        isSettings = false,
                        isUninstall = false
                    )
                }
            }

            if (blockedPackages.isNotEmpty() && isScreenInteractive) {
                monitoringHandler?.removeCallbacks(checkRunnable)
                monitoringHandler?.post(checkRunnable)
            }
        }

        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            prefs.unregisterOnSharedPreferenceChangeListener(prefChangeListener)
        } catch (_: Exception) {}
        try {
            unregisterReceiver(screenReceiver)
        } catch (_: Exception) {}
        try {
            unregisterReceiver(dateChangeReceiver)
        } catch (_: Exception) {}
        monitoringHandler?.removeCallbacks(overlayWatchdogRunnable)
        monitoringHandler?.removeCallbacksAndMessages(null)
        monitoringThread?.quitSafely()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        if (blockedPackages.isNotEmpty()) {
            val restartIntent = Intent(applicationContext, BlockerService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(restartIntent)
            } else {
                startService(restartIntent)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * Loads/refreshes configuration from SharedPreferences into in-memory variables.
     * Guarantees zero disk reads on monitoring loop ticks.
     */
    private fun loadConfigFromPrefs(key: String?) {
        if (key == null || key == "is_focus_active") {
            isFocusActive = prefs.getBoolean("is_focus_active", false)
            isFocusActiveCached = isFocusActive
        }
        if (key == null || key == "focus_end_time_ms") {
            focusEndTimeMs = prefs.getLong("focus_end_time_ms", 0L)
            focusEndTimeMsCached = focusEndTimeMs
        }
        if (key == null || key == "allow_settings_until") {
            allowSettingsUntilTimestamp = prefs.getLong("allow_settings_until", 0L)
        }
        if (key == null || key == "blocked_packages") {
            val saved = prefs.getStringSet("blocked_packages", null)
            if (saved != null) {
                blockedPackages = saved.toList()
                blockedPackagesSet = saved.toSet()
            }
        }
        if (key == null || key == "daily_budget_minutes") {
            val savedBudget = prefs.getInt("daily_budget_minutes", 45)
            dailyBudgetMillis = savedBudget * 60 * 1000L
            dailyBudgetMillisCached = dailyBudgetMillis
        }
        if (key == null || key == "friction_minutes") {
            val savedFriction = prefs.getInt("friction_minutes", 10)
            frictionIntervalMillis = savedFriction * 60 * 1000L
        }
        if (key == null || key == "app_specific_limits_json") {
            val savedLimitsJson = prefs.getString("app_specific_limits_json", null)
            if (savedLimitsJson != null) {
                try {
                    val json = org.json.JSONObject(savedLimitsJson)
                    val keys = json.keys()
                    appSpecificLimits.clear()
                    while (keys.hasNext()) {
                        val k = keys.next()
                        val ms = json.getInt(k) * 60 * 1000L
                        appSpecificLimits[k] = ms
                        if (isTikTokPackage(k)) {
                            for (v in TIKTOK_PACKAGES) {
                                appSpecificLimits[v] = ms
                            }
                        }
                    }
                    appSpecificLimitsMap = appSpecificLimits.toMap()
                } catch (_: Exception) {}
            }
        }
    }

    /**
     * Syncs today's authoritative usage from system UsageStatsManager (midnight to now).
     * Called only once every 30 seconds or upon configuration changes, completely
     * eliminating 1-second heavy 24-hour disk queries and mobile lag.
     */
    private fun syncTodayUsageFromSystem(now: Long) {
        lastFullUsageSyncTime = now
        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startOfToday = calendar.timeInMillis
        try {
            // 1. Android OS pre-aggregated daily stats
            val dailyList = usageStatsManager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startOfToday, now)
            if (dailyList != null) {
                for (stat in dailyList) {
                    val p = stat.packageName ?: continue
                    if (stat.totalTimeInForeground > 0L) {
                        val sec = stat.totalTimeInForeground / 1000L
                        val cur = todayUsageSecondsMap[p] ?: 0L
                        val maxSec = maxOf(cur, sec)
                        todayUsageSecondsMap[p] = maxSec
                        todayUsageSecondsMap[p.lowercase()] = maxSec
                    }
                }
            }

            // 2. High-precision event-based usage
            val allStats = UsageCalculator.calculateAllUsage(usageStatsManager, startOfToday, now)
            for ((pkg, systemMs) in allStats) {
                if (pkg.isNotEmpty() && systemMs > 0L) {
                    val systemSec = systemMs / 1000L
                    val inMemSec = todayUsageSecondsMap[pkg] ?: 0L
                    val maxSec = maxOf(systemSec, inMemSec)
                    todayUsageSecondsMap[pkg] = maxSec
                    todayUsageSecondsMap[pkg.lowercase()] = maxSec
                }
            }

            // 3. Sync TikTok usage across all package variants
            var maxTikTokSec = 0L
            for (v in TIKTOK_PACKAGES) {
                val s = todayUsageSecondsMap[v] ?: 0L
                if (s > maxTikTokSec) maxTikTokSec = s
            }
            if (maxTikTokSec > 0L) {
                for (v in TIKTOK_PACKAGES) {
                    todayUsageSecondsMap[v] = maxTikTokSec
                }
            }

            todayUsageSecondsCache = todayUsageSecondsMap.toMap()
        } catch (_: Exception) {}
    }

    /**
     * Checks if Xakame's Blocking Overlay is currently visible on the screen.
     */
    private fun isOverlayVisible(): Boolean {
        return MainActivity.isOverlayShowing
    }

    private fun isIgnoredForegroundEvent(packageName: String): Boolean {
        return packageName == this.packageName || packageName == "com.android.systemui"
    }

    private fun launchHardLock(
        blockedPkg: String,
        usageMs: Long,
        isSettings: Boolean = false,
        isUninstall: Boolean = false
    ) {
        if (!MainActivity.canShowOverlay()) return
        MainActivity.markOverlayShowing()

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            putExtra("showHardLock", true)
            putExtra("blockedPackage", blockedPkg)
            putExtra("todayUsageMs", usageMs)
            putExtra("isSettingsBlocked", isSettings)
            putExtra("isUninstallBlocked", isUninstall)
        }
        mainHandler.post {
            try {
                startActivity(launchIntent)
            } catch (_: Exception) {}
        }
    }

    private fun launchFrictionBreath(blockedPkg: String) {
        if (!MainActivity.canShowOverlay()) return
        MainActivity.markOverlayShowing()

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            putExtra("showFrictionBreath", true)
            putExtra("blockedPackage", blockedPkg)
        }
        mainHandler.post {
            try {
                startActivity(launchIntent)
            } catch (_: Exception) {}
        }
    }

    /**
     * Core foreground monitoring & continuous rule enforcement tick.
     * Runs strictly on monitoring background thread every 150-1000ms.
     */
    private fun checkForegroundApp(): Long {
        val now = System.currentTimeMillis()

        // 1. Sync full usage from system once every 30 seconds
        if (now - lastFullUsageSyncTime >= 30_000L) {
            syncTodayUsageFromSystem(now)
        }

        // 2. Query incremental events (only recent delta since last tick)
        val startTime = if (currentForegroundPackage == null || lastEventCheckTime == 0L) {
            now - 60_000L // 60-second fallback lookback only if foreground app is currently unknown
        } else {
            maxOf(0L, lastEventCheckTime - 2000L)
        }
        lastEventCheckTime = now

        try {
            val usageEvents = usageStatsManager.queryEvents(startTime, now)
            val event = UsageEvents.Event()

            while (usageEvents.hasNextEvent()) {
                usageEvents.getNextEvent(event)
                if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                    val pkg = event.packageName
                    if (!isIgnoredForegroundEvent(pkg)) {
                        // Update persistent foreground state chronologically
                        currentForegroundPackage = pkg
                        currentForegroundClass = event.className
                    }
                }
            }
        } catch (_: Exception) {}

        // CRITICAL: If no new MOVE_TO_FOREGROUND events were produced, currentForegroundPackage
        // remains set to the last opened app (e.g., TikTok) to eliminate the sneak-in bug!
        val fgPkg = currentForegroundPackage
        val fgCls = currentForegroundClass

        val isFocusEnforced = isFocusActive && (focusEndTimeMs <= 0L || now < focusEndTimeMs)
        val isLimitEnforced = isAnyBlockedAppLimitExceeded()
        val isProtectionActive = isFocusEnforced || isLimitEnforced
        isEnforcementStateActive = isProtectionActive
        prefs.edit().putBoolean("is_any_limit_exceeded", isLimitEnforced).commit()

        // Fast 150ms check interval when protection is active for instantaneous enforcement
        val pollInterval = if (isProtectionActive) 150L else 1000L

        if (fgPkg == null || isCriticalSystemApp(fgPkg)) {
            return pollInterval
        }

        if (isProtectionActive && isScreenInteractive && !isFastCheckScheduled) {
            isFastCheckScheduled = true
            monitoringHandler?.post(fastCheckRunnable)
        }

        // ── Automatic Package Installer / Uninstaller Interception ──
        if (isUninstallerApp(fgPkg, fgCls)) {
            if (now < allowSettingsUntilTimestamp) {
                return pollInterval
            }

            // ONLY intercept if Accessibility confirmed it is specifically targeting Xakame
            if (isProtectionActive && isXakameUninstallBlocked) {
                if (!isOverlayVisible()) {
                    launchHardLock(
                        blockedPkg = fgPkg,
                        usageMs = 0L,
                        isSettings = true,
                        isUninstall = true
                    )
                }
                return 150L
            }
            return pollInterval
        }

        // ── Surgical Android Settings Sub-Screen Guard ──
        if (isDangerousSettingsSubScreen(fgPkg, fgCls, now)) {
            if (now < allowSettingsUntilTimestamp) {
                return pollInterval
            }

            if (isProtectionActive) {
                if (!isOverlayVisible()) {
                    launchHardLock(
                        blockedPkg = fgPkg,
                        usageMs = 0L,
                        isSettings = true,
                        isUninstall = false
                    )
                }
                return 150L
            }
            return pollInterval
        }

        val isTargetBlocked = (fgPkg != packageName && fgPkg != "com.example.casood") &&
                (blockedPackages.contains(fgPkg) ||
                (isTikTokPackage(fgPkg) && blockedPackages.any { isTikTokPackage(it) }))

        // Increment in-memory second counter if currently inside a blocked app
        if (isTargetBlocked) {
            val currentSec = todayUsageSecondsMap[fgPkg] ?: 0L
            todayUsageSecondsMap[fgPkg] = currentSec + 1L
            todayUsageSecondsCache = todayUsageSecondsMap.toMap()
        }

        // 3. Session tracking for 15-Minute Friction Breath
        if (fgPkg == currentSessionPackage) {
            if (isTargetBlocked) {
                val sessionElapsed = now - currentSessionStartTime
                if (sessionElapsed >= frictionIntervalMillis && !frictionTriggeredForSession) {
                    frictionTriggeredForSession = true
                    if (!isOverlayVisible()) {
                        launchFrictionBreath(fgPkg)
                    }
                    return pollInterval
                }
            }
        } else {
            currentSessionPackage = fgPkg
            currentSessionStartTime = now
            frictionTriggeredForSession = false
        }

        // 4. Continuous Enforcement on Every Tick (Hard Budget & Focus Mode)
        if (isTargetBlocked) {
            val passExpiry = if (isTikTokPackage(fgPkg)) {
                var maxPass = emergencyPassUntil[fgPkg] ?: 0L
                for (v in TIKTOK_PACKAGES) {
                    val p = emergencyPassUntil[v] ?: 0L
                    if (p > maxPass) maxPass = p
                }
                maxPass
            } else {
                emergencyPassUntil[fgPkg] ?: 0L
            }
            if (now < passExpiry) {
                return pollInterval
            }

            val usedSeconds = getEffectiveUsageSec(fgPkg)
            val effectiveLimitMs = getEffectiveLimitMs(fgPkg)
            val effectiveLimitSeconds = effectiveLimitMs / 1000L

            // 80% Usage Warning notification
            val threshold80 = (effectiveLimitSeconds * 0.8).toLong()
            if (usedSeconds >= threshold80 && usedSeconds < effectiveLimitSeconds && !notified80Set.contains(fgPkg)) {
                notified80Set.add(fgPkg)
                val remainingSec = effectiveLimitSeconds - usedSeconds
                val remainingMin = maxOf(1L, remainingSec / 60L)
                val appName = getCleanAppLabel(fgPkg)
                sendAlertNotification(
                    id = fgPkg.hashCode() + 80,
                    title = "Digniin: $appName ⏳",
                    message = "Waxaa kuu haray kaliya $remainingMin daqiiqo oo ah xadkaagii maanta."
                )
            }

            val isLimitExceeded = effectiveLimitSeconds > 0 && usedSeconds >= effectiveLimitSeconds

            if (isLimitExceeded) {
                if (!notified100Set.contains(fgPkg)) {
                    notified100Set.add(fgPkg)
                    val appName = getCleanAppLabel(fgPkg)
                    sendAlertNotification(
                        id = fgPkg.hashCode() + 100,
                        title = "Xadkaagii Wuu Dhammaaday 🔒",
                        message = "$appName maanta waa la xannibay maadaama aad xadkaagii maanta gaartay."
                    )
                }
            }

            if (isLimitExceeded || isFocusEnforced) {
                // User is in a blocked app that has expired or during Focus Mode.
                // If overlay is not visible, immediately re-display it to prevent sneak-in scrolling!
                if (!isOverlayVisible()) {
                    launchHardLock(
                        blockedPkg = fgPkg,
                        usageMs = usedSeconds * 1000L,
                        isSettings = false,
                        isUninstall = false
                    )
                }
            }
        }

        return pollInterval
    }

    private fun isUninstallerApp(packageName: String, className: String?): Boolean {
        val pkg = packageName.lowercase()
        if (pkg == "com.android.packageinstaller" ||
            pkg == "com.google.android.packageinstaller" ||
            pkg == "com.samsung.android.packageinstaller" ||
            pkg.endsWith(".packageinstaller")) {
            return true
        }
        if (!className.isNullOrEmpty()) {
            val cls = className.lowercase()
            if (cls.contains("uninstalleractivity") ||
                cls.contains("uninstallappprogress") ||
                cls.contains("uninstallalert") ||
                cls.contains("uninstalldialog") ||
                cls.contains("packageinstaller") ||
                cls.contains("deletepackage")) {
                return true
            }
        }
        return false
    }

    private fun isDangerousSettingsSubScreen(packageName: String, className: String?, now: Long): Boolean {
        // ULTRA-SURGICAL: Intercept ONLY Xakame's own App Info / Permission / Overlay screen!
        // Display, Sound, Wi-Fi, and other apps' settings are 100% allowed.
        return isXakameSettingsBlocked
    }

    private fun isMainSettingsHomepage(cls: String): Boolean {
        return cls == "com.android.settings.settings" ||
               cls == "com.android.settings.homepage.settingshomepageactivity" ||
               cls.endsWith(".settingshomepageactivity") ||
               cls.endsWith(".mainsettings") ||
               cls == "com.google.android.settings.settings"
    }

    private fun isAnyBlockedAppLimitExceeded(): Boolean {
        if (blockedPackages.isEmpty()) return false
        for (pkg in blockedPackages) {
            val limitMs = getEffectiveLimitMs(pkg)
            val limitSec = limitMs / 1000L
            val usedSec = getEffectiveUsageSec(pkg)
            if (limitSec > 0 && usedSec >= limitSec) {
                return true
            }
        }
        return false
    }

    private fun isCriticalSystemApp(packageName: String): Boolean {
        val pkg = packageName.lowercase()
        return pkg.contains("dialer") || pkg.contains("telecom") || pkg.contains("telephony") ||
               pkg.contains("phone") || pkg.contains("emergency") || pkg.contains("sos") ||
               pkg.contains("safetyhub") || pkg == "com.android.systemui" ||
               pkg == "com.google.android.gms" || pkg == "com.example.casood"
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

    private fun sendAlertNotification(id: Int, title: String, message: String) {
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val openIntent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = android.app.PendingIntent.getActivity(
                this,
                id,
                openIntent,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
                } else {
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT
                }
            )

            val notification = NotificationCompat.Builder(this, "xakame_alerts")
                .setContentTitle(title)
                .setContentText(message)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentIntent(pendingIntent)
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .build()

            manager.notify(id, notification)
        } catch (_: Exception) {}
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                "blocker_channel",
                "Focus Blocker",
                NotificationManager.IMPORTANCE_LOW
            )
            val alertsChannel = NotificationChannel(
                "xakame_alerts",
                "Xakame Alerts & Reminders",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Xakame app limit and motivation notifications"
                enableVibration(true)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
            manager.createNotificationChannel(alertsChannel)
        }
    }
}
