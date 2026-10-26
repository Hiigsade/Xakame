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
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import java.util.Calendar

class BlockerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var usageStatsManager: UsageStatsManager
    private lateinit var powerManager: PowerManager
    private var blockedPackages = listOf<String>()

    // Configurable Hard Budget and Friction intervals
    private var dailyBudgetMillis = 45 * 60 * 1000L      // 45 minutes default
    private var frictionIntervalMillis = 10 * 60 * 1000L // 10 minutes default
    private val appSpecificLimits = mutableMapOf<String, Long>()

    // Temporary emergency unlock passes (package -> expiry timestamp)
    private val emergencyPassUntil = mutableMapOf<String, Long>()

    // Continuous session tracking for 15-minute Friction Breath
    private var currentSessionPackage: String? = null
    private var currentSessionStartTime = 0L
    private var frictionTriggeredForSession = false

    private var isScreenInteractive = true

    // Dynamic screen receiver to pause polling completely when screen is off (saves 80%+ battery)
    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    handler.removeCallbacks(checkRunnable)
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    isScreenInteractive = true
                    if (blockedPackages.isNotEmpty()) {
                        handler.removeCallbacks(checkRunnable)
                        handler.post(checkRunnable)
                    }
                }
            }
        }
    }

    // Dynamic receiver for midnight date transition, manual time shifts, and timezone changes
    private val dateChangeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            // Fresh local calendar day: clear yesterday's temporary passes and reset session state
            emergencyPassUntil.clear()
            currentSessionPackage = null
            currentSessionStartTime = 0L
            frictionTriggeredForSession = false

            if (blockedPackages.isNotEmpty() && isScreenInteractive) {
                handler.removeCallbacks(checkRunnable)
                handler.post(checkRunnable)
            }
        }
    }

    private val checkRunnable = object : Runnable {
        override fun run() {
            if (!isScreenInteractive) return
            val nextDelay = checkForegroundApp()
            handler.postDelayed(this, nextDelay)
        }
    }

    private lateinit var prefs: android.content.SharedPreferences

    override fun onCreate() {
        super.onCreate()
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        isScreenInteractive = powerManager.isInteractive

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

        prefs = getSharedPreferences("xakame_blocker_prefs", Context.MODE_PRIVATE)

        // Restore saved blocked packages across restarts
        val saved = prefs.getStringSet("blocked_packages", null)
        if (saved != null) {
            blockedPackages = saved.toList()
        }
        val savedBudget = prefs.getInt("daily_budget_minutes", 45)
        dailyBudgetMillis = savedBudget * 60 * 1000L

        val savedFriction = prefs.getInt("friction_minutes", 10)
        frictionIntervalMillis = savedFriction * 60 * 1000L

        val savedLimitsJson = prefs.getString("app_specific_limits_json", null)
        if (savedLimitsJson != null) {
            try {
                val json = org.json.JSONObject(savedLimitsJson)
                val keys = json.keys()
                while (keys.hasNext()) {
                    val key = keys.next()
                    appSpecificLimits[key] = json.getInt(key) * 60 * 1000L
                }
            } catch (_: Exception) {}
        }

        createNotificationChannel()
        val notification = NotificationCompat.Builder(this, "blocker_channel")
            .setContentTitle("Xakame Focus Active")
            .setContentText("Ilaalinta waqtigaaga iyo foojignaantaada.")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .build()

        startForeground(1, notification)

        if (blockedPackages.isNotEmpty() && isScreenInteractive) {
            handler.removeCallbacks(checkRunnable)
            handler.post(checkRunnable)
        }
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
            } else {
                for (p in blockedPackages) {
                    emergencyPassUntil[p] = expiry
                }
            }
            currentSessionPackage?.let { emergencyPassUntil[it] = expiry }
            currentSessionStartTime = System.currentTimeMillis()
            frictionTriggeredForSession = false
            return START_STICKY
        }

        if (action == "RESET_FRICTION") {
            currentSessionStartTime = System.currentTimeMillis()
            frictionTriggeredForSession = false
            return START_STICKY
        }

        val packages = intent?.getStringArrayListExtra("packages")
        val budgetMinutes = intent?.getIntExtra("budgetMinutes", 45) ?: 45
        val frictionMinutes = intent?.getIntExtra("frictionMinutes", 10) ?: 10
        val limitsBundle = intent?.getBundleExtra("appLimitsBundle")

        dailyBudgetMillis = budgetMinutes * 60 * 1000L
        frictionIntervalMillis = frictionMinutes * 60 * 1000L

        if (limitsBundle != null) {
            appSpecificLimits.clear()
            val limitsJson = org.json.JSONObject()
            for (key in limitsBundle.keySet()) {
                val mins = limitsBundle.getInt(key)
                appSpecificLimits[key] = mins * 60 * 1000L
                limitsJson.put(key, mins)
            }
            prefs.edit().putString("app_specific_limits_json", limitsJson.toString()).apply()
        }

        prefs.edit()
            .putInt("daily_budget_minutes", budgetMinutes)
            .putInt("friction_minutes", frictionMinutes)
            .apply()

        if (packages != null) {
            blockedPackages = packages
            prefs.edit().putStringSet("blocked_packages", packages.toSet()).apply()
            if (isScreenInteractive) {
                handler.removeCallbacks(checkRunnable)
                handler.post(checkRunnable)
            }
        } else if (blockedPackages.isNotEmpty() && isScreenInteractive) {
            handler.removeCallbacks(checkRunnable)
            handler.post(checkRunnable)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            unregisterReceiver(screenReceiver)
        } catch (_: Exception) {}
        try {
            unregisterReceiver(dateChangeReceiver)
        } catch (_: Exception) {}
        handler.removeCallbacks(checkRunnable)
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        // Ensure BlockerService is resilient and restarts if Xakame is swiped away from Recents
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

    private fun checkForegroundApp(): Long {
        var pollInterval = 800L // Gentle default interval when non-blocked app or home is active
        val now = System.currentTimeMillis()
        val endTime = now
        val startTime = now - 2000 // Look back 2 seconds
        val usageEvents = usageStatsManager.queryEvents(startTime, endTime)
        val event = UsageEvents.Event()
        var currentForegroundPackage: String? = null

        while (usageEvents.hasNextEvent()) {
            usageEvents.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                currentForegroundPackage = event.packageName
            }
        }

        if (currentForegroundPackage == null || isCriticalSystemApp(currentForegroundPackage)) return pollInterval

        if (blockedPackages.contains(currentForegroundPackage)) {
            // Monitored app active: poll every 500ms for snappy friction response
            pollInterval = 500L
        }

        // 1. Session tracking for 15-Minute Friction Breath
        if (currentForegroundPackage == currentSessionPackage) {
            if (blockedPackages.contains(currentForegroundPackage)) {
                val sessionElapsed = now - currentSessionStartTime
                if (sessionElapsed >= frictionIntervalMillis && !frictionTriggeredForSession) {
                    frictionTriggeredForSession = true
                    val launchIntent = Intent(this, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                        putExtra("showFrictionBreath", true)
                        putExtra("blockedPackage", currentForegroundPackage)
                    }
                    startActivity(launchIntent)
                    return pollInterval
                }
            }
        } else {
            currentSessionPackage = currentForegroundPackage
            currentSessionStartTime = now
            frictionTriggeredForSession = false
        }

        // 2. Hard Budget Check (No 3-minute passive loophole)
        if (blockedPackages.contains(currentForegroundPackage)) {
            // Check if emergency pass is currently active
            val passExpiry = emergencyPassUntil[currentForegroundPackage] ?: 0L
            if (now < passExpiry) {
                // Emergency pass active, let user continue for allocated minutes
                return pollInterval
            }

            // Calculate today's elapsed usage from local midnight
            val calendar = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val startOfToday = calendar.timeInMillis

            // Authoritative event-based session calculation (strictly bounded within [startOfToday, now])
            // Eliminates multi-bucket aggregation leakage where yesterday's stats carried over.
            val todayUsage = UsageCalculator.calculatePackageUsage(
                usageStatsManager,
                currentForegroundPackage,
                startOfToday,
                now
            )

            val effectiveLimit = appSpecificLimits[currentForegroundPackage] ?: dailyBudgetMillis
            if (todayUsage >= effectiveLimit) {
                // Hard Budget exceeded! Trigger Hard Lock Overlay!
                val launchIntent = Intent(this, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                    putExtra("showHardLock", true)
                    putExtra("blockedPackage", currentForegroundPackage)
                    putExtra("todayUsageMs", todayUsage)
                }
                startActivity(launchIntent)
            }
        }

        return pollInterval
    }

    private fun isCriticalSystemApp(packageName: String): Boolean {
        val pkg = packageName.lowercase()
        return pkg.contains("dialer") || pkg.contains("telecom") || pkg.contains("telephony") ||
               pkg.contains("phone") || pkg.contains("emergency") || pkg.contains("sos") ||
               pkg.contains("safetyhub") || pkg == "com.android.settings" ||
               pkg == "com.google.android.settings" || pkg == "com.android.systemui" ||
               pkg == "com.google.android.gms" || pkg == "com.example.casood"
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "blocker_channel",
                "Focus Blocker",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }
}
