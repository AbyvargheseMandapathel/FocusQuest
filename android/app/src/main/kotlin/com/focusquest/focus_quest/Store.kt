package com.focusquest.focus_quest

import android.content.Context
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Config is written by Flutter; runtime counters are written by the blocker service. */
class Store(context: Context) {
    private val prefs = context.getSharedPreferences("focusquest", Context.MODE_PRIVATE)

    var configJson: String
        get() = prefs.getString("config", "{}")!!
        set(v) = prefs.edit().putString("config", v).apply()

    var progressJson: String
        get() = prefs.getString("progress", "{}")!!
        set(v) = prefs.edit().putString("progress", v).apply()

    fun config() = JSONObject(configJson)

    private fun today() = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    /** Counters for today: emergency, resisted, opened. */
    fun count(key: String) = prefs.getInt("$key@${today()}", 0)

    fun bump(key: String) = prefs.edit().putInt("$key@${today()}", count(key) + 1).apply()

    fun emergencyUntil(pkg: String) = prefs.getLong("until:$pkg", 0L)

    fun startEmergency(pkg: String, until: Long, reason: String) {
        bump("emergency")
        prefs.edit().putLong("until:$pkg", until).putString("lastReason", reason).apply()
    }
}
