package com.focusquest.focus_quest

import android.content.ComponentName
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val store = Store(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "focusquest").setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> result.success(mapOf("config" to store.configJson, "progress" to store.progressJson))
                "saveConfig" -> { store.configJson = call.arguments as String; result.success(null) }
                "saveProgress" -> { store.progressJson = call.arguments as String; result.success(null) }
                "stats" -> background(result) {
                    val now = System.currentTimeMillis()
                    val week = (6 downTo 0).map { d ->
                        val end = if (d == 0) now else Usage.midnight(d - 1)
                        Usage.between(this, Usage.midnight(d), end).values.sum()
                    }
                    // Yesterday up to the same time of day, for a fair comparison.
                    val soFar = Usage.between(this, Usage.midnight(1), now - 86_400_000L).values.sum()
                    mapOf(
                        "usage" to Usage.today(this), "week" to week, "yesterdaySoFar" to soFar,
                        "usageAccess" to Usage.hasPermission(this), "blockerOn" to blockerEnabled(),
                        "resisted" to store.count("resisted"), "opened" to store.count("opened"),
                        "emergencies" to store.count("emergency"),
                    )
                }
                "apps" -> background(result) { installedApps() }
                "openUsageAccess" -> { open(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)); result.success(null) }
                "openAccessibility" -> { open(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)); result.success(null) }
                "openAppInfo" -> {
                    open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                    result.success(null)
                }
                "sound" -> { val ms = (call.arguments as Number).toLong(); if (ms > 0) Noise.start(ms) else Noise.stop(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    private fun open(intent: Intent) = startActivity(intent)

    private fun background(result: MethodChannel.Result, work: () -> Any) {
        thread {
            val outcome = runCatching(work)
            Handler(Looper.getMainLooper()).post {
                outcome.fold({ result.success(it) }, { result.error("failed", it.message, null) })
            }
        }
    }

    private fun blockerEnabled(): Boolean {
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
        val mine = ComponentName(this, BlockerService::class.java)
        return enabled.split(':').any { ComponentName.unflattenFromString(it) == mine }
    }

    private fun installedApps(): List<Map<String, Any>> {
        val launch = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val launchers = Usage.launchers(this)
        return packageManager.queryIntentActivities(launch, 0)
            .map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }
            .filter { it.packageName != packageName && it.packageName !in launchers && it.packageName != "com.android.settings" }
            .map { info ->
                val icon = packageManager.getApplicationIcon(info)
                val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
                icon.setBounds(0, 0, 96, 96)
                icon.draw(Canvas(bitmap))
                val png = ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                mapOf(
                    "pkg" to info.packageName,
                    "name" to packageManager.getApplicationLabel(info).toString(),
                    "category" to category(info),
                    "icon" to png.toByteArray(),
                )
            }
    }

    private fun category(info: ApplicationInfo): String {
        val p = info.packageName
        if (listOf("instagram", "facebook", "twitter", "reddit", "snapchat", "tiktok", "musically", "discord", "threads", "linkedin", "pinterest").any { it in p }) return "Social"
        if (listOf("youtube", "netflix", "hotstar", "primevideo", "amazon.avod", "twitch", "jiocinema").any { it in p }) return "Video"
        return when (info.category) {
            ApplicationInfo.CATEGORY_GAME -> "Games"
            ApplicationInfo.CATEGORY_SOCIAL -> "Social"
            ApplicationInfo.CATEGORY_VIDEO -> "Video"
            ApplicationInfo.CATEGORY_AUDIO -> "Music"
            ApplicationInfo.CATEGORY_NEWS -> "News"
            ApplicationInfo.CATEGORY_PRODUCTIVITY -> "Productivity"
            else -> "Other"
        }
    }
}
