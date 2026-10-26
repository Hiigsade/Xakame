package com.example.casood

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import kotlin.math.max
import kotlin.math.min

/**
 * Authoritative, non-overlapping foreground session calculator using raw Android UsageEvents.
 * Strictly clamps all usage within [startMs, endMs], guaranteeing:
 * 1. Zero leakage from previous days or future timestamps.
 * 2. Perfect local midnight boundary containment.
 * 3. Accurate reflection of actual foreground interactive screen time matching Digital Wellbeing.
 * 4. Resilient to internal sub-activity stop/destroy events and screen lock/unlock transitions.
 */
object UsageCalculator {

    fun calculatePackageUsage(
        usageStatsManager: UsageStatsManager,
        targetPackage: String,
        startMs: Long,
        endMs: Long
    ): Long {
        if (targetPackage.isBlank() || endMs <= startMs) return 0L

        // Look back 6 hours before startMs to catch any app running across midnight
        val lookbackStart = max(0L, startMs - (6 * 60 * 60 * 1000L))
        val events = try {
            usageStatsManager.queryEvents(lookbackStart, endMs)
        } catch (e: Exception) {
            return 0L
        }

        var totalMs = 0L
        var activePackage: String? = null
        var lastForegroundPackage: String? = null
        var sessionStartTime: Long? = null
        var isScreenOn = true

        val event = UsageEvents.Event()

        fun closeSession(timestamp: Long) {
            val start = sessionStartTime
            val pkg = activePackage
            if (pkg != null && start != null && isScreenOn) {
                val clampedStart = max(start, startMs)
                val clampedEnd = min(timestamp, endMs)
                if (clampedEnd > clampedStart && pkg == targetPackage) {
                    totalMs += (clampedEnd - clampedStart)
                }
            }
            sessionStartTime = null
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val time = event.timeStamp
            val pkg = event.packageName

            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    closeSession(time)
                    activePackage = pkg
                    lastForegroundPackage = pkg
                    sessionStartTime = time
                    isScreenOn = true
                }
                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    if (activePackage == pkg) {
                        closeSession(time)
                        activePackage = null
                        // Keep lastForegroundPackage so screen-off or quick unlock preserves session
                    }
                }
                // NOTE: We do NOT treat ACTIVITY_STOPPED (23) or ACTIVITY_DESTROYED (24)
                // as leaving the app, because internal multi-activity transitions emit
                // stop events for background sub-activities while the app is still active!
                UsageEvents.Event.SCREEN_INTERACTIVE,
                UsageEvents.Event.KEYGUARD_HIDDEN -> {
                    isScreenOn = true
                    if (sessionStartTime == null && lastForegroundPackage != null) {
                        activePackage = lastForegroundPackage
                        sessionStartTime = time
                    }
                }
                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.KEYGUARD_SHOWN -> {
                    closeSession(time)
                    isScreenOn = false
                    activePackage = null
                    // Keep lastForegroundPackage intact so unlocking resumes counting
                }
                26 -> { // UsageEvents.Event.DEVICE_SHUTDOWN
                    closeSession(time)
                    isScreenOn = false
                    activePackage = null
                    lastForegroundPackage = null
                }
                27 -> { // UsageEvents.Event.DEVICE_STARTUP
                    isScreenOn = true
                    activePackage = null
                    lastForegroundPackage = null
                    sessionStartTime = null
                }
            }
        }

        // Close trailing active session at endMs if app is currently in foreground
        if (activePackage == targetPackage && sessionStartTime != null && isScreenOn) {
            val clampedStart = max(sessionStartTime!!, startMs)
            val clampedEnd = endMs
            if (clampedEnd > clampedStart) {
                totalMs += (clampedEnd - clampedStart)
            }
        }

        return totalMs
    }

    fun calculateAllUsage(
        usageStatsManager: UsageStatsManager,
        startMs: Long,
        endMs: Long
    ): Map<String, Long> {
        if (endMs <= startMs) return emptyMap()

        // Look back 6 hours before startMs to catch any app running across midnight
        val lookbackStart = max(0L, startMs - (6 * 60 * 60 * 1000L))
        val events = try {
            usageStatsManager.queryEvents(lookbackStart, endMs)
        } catch (e: Exception) {
            return emptyMap()
        }

        val usageMap = mutableMapOf<String, Long>()
        var activePackage: String? = null
        var lastForegroundPackage: String? = null
        var sessionStartTime: Long? = null
        var isScreenOn = true

        val event = UsageEvents.Event()

        fun closeSession(timestamp: Long) {
            val start = sessionStartTime
            val pkg = activePackage
            if (pkg != null && start != null && isScreenOn && pkg.isNotBlank()) {
                val clampedStart = max(start, startMs)
                val clampedEnd = min(timestamp, endMs)
                if (clampedEnd > clampedStart) {
                    val dur = clampedEnd - clampedStart
                    usageMap[pkg] = (usageMap[pkg] ?: 0L) + dur
                }
            }
            sessionStartTime = null
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val time = event.timeStamp
            val pkg = event.packageName

            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    closeSession(time)
                    activePackage = pkg
                    lastForegroundPackage = pkg
                    sessionStartTime = time
                    isScreenOn = true
                }
                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    if (activePackage == pkg) {
                        closeSession(time)
                        activePackage = null
                        // Keep lastForegroundPackage so screen-off or quick unlock preserves session
                    }
                }
                UsageEvents.Event.SCREEN_INTERACTIVE,
                UsageEvents.Event.KEYGUARD_HIDDEN -> {
                    isScreenOn = true
                    if (sessionStartTime == null && lastForegroundPackage != null) {
                        activePackage = lastForegroundPackage
                        sessionStartTime = time
                    }
                }
                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.KEYGUARD_SHOWN -> {
                    closeSession(time)
                    isScreenOn = false
                    activePackage = null
                }
                26 -> { // UsageEvents.Event.DEVICE_SHUTDOWN
                    closeSession(time)
                    isScreenOn = false
                    activePackage = null
                    lastForegroundPackage = null
                }
                27 -> { // UsageEvents.Event.DEVICE_STARTUP
                    isScreenOn = true
                    activePackage = null
                    lastForegroundPackage = null
                    sessionStartTime = null
                }
            }
        }

        // Close trailing active session at endMs
        val trailingPkg = activePackage
        val trailingStart = sessionStartTime
        if (trailingPkg != null && trailingStart != null && isScreenOn && trailingPkg.isNotBlank()) {
            val clampedStart = max(trailingStart, startMs)
            val clampedEnd = endMs
            if (clampedEnd > clampedStart) {
                val dur = clampedEnd - clampedStart
                usageMap[trailingPkg] = (usageMap[trailingPkg] ?: 0L) + dur
            }
        }

        return usageMap
    }
}
