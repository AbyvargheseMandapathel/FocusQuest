package com.focusquest.focus_quest

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Process
import java.util.Calendar

object Usage {
    fun hasPermission(c: Context): Boolean {
        val ops = c.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val mode = ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), c.packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun midnight(daysAgo: Int): Long = Calendar.getInstance().apply {
        add(Calendar.DAY_OF_YEAR, -daysAgo)
        set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
    }.timeInMillis

    fun launchers(c: Context): Set<String> {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return c.packageManager.queryIntentActivities(home, 0).map { it.activityInfo.packageName }.toSet()
    }

    /** Foreground milliseconds per package between two instants. */
    fun between(c: Context, from: Long, to: Long): Map<String, Long> {
        if (!hasPermission(c)) return emptyMap()
        val manager = c.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = manager.queryEvents(from, to)
        val event = UsageEvents.Event()
        val resumed = HashMap<String, HashSet<String>>()
        val since = HashMap<String, Long>()
        val total = HashMap<String, Long>()
        val seen = HashSet<String>()

        fun close(pkg: String, at: Long) {
            val start = since.remove(pkg) ?: return
            total[pkg] = (total[pkg] ?: 0L) + (at - start)
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName
            val cls = event.className ?: ""
            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    seen.add(pkg)
                    resumed.getOrPut(pkg) { HashSet() }.add(cls)
                    since.putIfAbsent(pkg, event.timeStamp)
                }
                UsageEvents.Event.ACTIVITY_PAUSED, UsageEvents.Event.ACTIVITY_STOPPED -> {
                    // Already in the foreground when the window began.
                    if (seen.add(pkg) && event.eventType == UsageEvents.Event.ACTIVITY_PAUSED) since[pkg] = from
                    val set = resumed[pkg]
                    set?.remove(cls)
                    if (set == null || set.isEmpty()) close(pkg, event.timeStamp)
                }
                UsageEvents.Event.SCREEN_NON_INTERACTIVE, UsageEvents.Event.DEVICE_SHUTDOWN -> {
                    since.keys.toList().forEach { close(it, event.timeStamp) }
                    resumed.clear()
                }
            }
        }
        since.keys.toList().forEach { close(it, to) }
        launchers(c).forEach { total.remove(it) }
        return total
    }

    fun today(c: Context) = between(c, midnight(0), System.currentTimeMillis())
}
