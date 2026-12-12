package com.focusquest.focus_quest

import android.accessibilityservice.AccessibilityService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.provider.Telephony
import android.telecom.TelecomManager
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.InputMethodManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import kotlin.math.ceil

class BlockerService : AccessibilityService() {
    private lateinit var store: Store
    private val handler = Handler(Looper.getMainLooper())
    private var current = ""
    private var overlay: View? = null
    private var overlayFor = ""
    private var audioFocus: AudioFocusRequest? = null

    /** When the user's "yes" for a package runs out. */
    private val allowedUntil = HashMap<String, Long>()
    private val leftAt = HashMap<String, Long>()
    private var usedCache: Map<String, Long> = emptyMap()
    private var usedAt = 0L

    private val screenOff = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            allowedUntil.clear()
            current = ""
            hide()
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            if (current.isNotEmpty() && overlay == null) check(current, false)
            handler.postDelayed(this, 2000)
        }
    }

    override fun onServiceConnected() {
        store = Store(this)
        registerReceiver(screenOff, IntentFilter(Intent.ACTION_SCREEN_OFF))
        handler.post(tick)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        runCatching { unregisterReceiver(screenOff) }
        hide()
        super.onDestroy()
    }

    override fun onInterrupt() {}

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        val cls = event.className?.toString() ?: return
        // Only real screens count; keyboards, dialogs, the shade and our overlay do not.
        if (runCatching { packageManager.getActivityInfo(ComponentName(pkg, cls), 0) }.isFailure) return
        if (pkg == "com.android.systemui" || isKeyboard(pkg) || pkg == current) return

        if (current.isNotEmpty()) leftAt[current] = System.currentTimeMillis()
        current = pkg
        if (overlayFor != pkg) hide()
        check(pkg, true)
    }

    private fun isKeyboard(pkg: String) =
        (getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager).enabledInputMethodList.any { it.packageName == pkg }

    /** Apps that must never be blocked. */
    private fun essential(pkg: String): Boolean {
        if (pkg == packageName || pkg in Usage.launchers(this)) return true
        val dialer = (getSystemService(TELECOM_SERVICE) as TelecomManager).defaultDialerPackage
        val settings = packageManager.resolveActivity(Intent(Settings.ACTION_SETTINGS), 0)?.activityInfo?.packageName
        return pkg == dialer || pkg == settings || pkg == Telephony.Sms.getDefaultSmsPackage(this) ||
            pkg.contains("packageinstaller") || pkg.contains("permissioncontroller") || pkg.contains("emergency")
    }

    private fun used(pkg: String): Long {
        val now = System.currentTimeMillis()
        if (now - usedAt > 5000) {
            usedCache = Usage.today(this)
            usedAt = now
        }
        return usedCache[pkg] ?: 0L
    }

    private fun check(pkg: String, justOpened: Boolean) {
        if (essential(pkg)) return
        val config = store.config()
        val app = config.optJSONObject("apps")?.optJSONObject(pkg)
        val listed = app != null && app.optBoolean("enabled")
        val now = System.currentTimeMillis()

        val focus = config.optJSONObject("focus")
        if (focus != null && focus.optLong("until") > now) {
            val strict = focus.optBoolean("strict") && packageManager.getLaunchIntentForPackage(pkg) != null
            if ((focus.optBoolean("block") && listed) || strict) {
                showFocus(pkg, focus.optLong("until") - now)
                return
            }
        }
        if (!listed) return

        // A trip of a few seconds elsewhere (share sheet, file picker) is not a new open.
        if (justOpened && now - (leftAt[pkg] ?: 0L) > GRACE_MS) allowedUntil.remove(pkg)

        val limit = app!!.optInt("limit") * 60_000L
        val emergencyLeft = store.emergencyUntil(pkg) - now
        val left = if (emergencyLeft > 0) emergencyLeft else limit - used(pkg)

        if (left <= 0) {
            allowedUntil.remove(pkg)
            showBlocked(pkg, config)
        } else if ((allowedUntil[pkg] ?: 0L) <= now) {
            showAsk(pkg, left, emergencyLeft > 0)
        }
    }

    // ---------- Screens ----------

    private fun label(pkg: String) = runCatching {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    }.getOrDefault(pkg)

    private fun minutes(ms: Long) = ceil(ms / 60000.0).toInt()

    private fun showAsk(pkg: String, left: Long, emergency: Boolean) {
        val name = label(pkg)
        val views = mutableListOf<View>(
            text("Do you really need $name right now?", 24f, Color.WHITE),
            text("${minutes(left)} min left " + (if (emergency) "of your emergency pass" else "today") +
                " · you said no ${store.count("resisted")} times today", 14f, MUTED),
            button("No, take me back", true) { leave() },
        )
        val choices = listOf(2, 5, 10, 15).filter { it <= minutes(left) }.ifEmpty { listOf(minutes(left)) }
        val row = LinearLayout(this)
        choices.forEach { m ->
            row.addView(button("$m min", false) {
                store.bump("opened")
                allowedUntil[pkg] = System.currentTimeMillis() + m * 60_000L
                hide()
            }, LinearLayout.LayoutParams(0, -2, 1f).apply { setMargins(dp(3), 0, dp(3), 0) })
        }
        val yes = column(listOf(text("Yes, I need it for:", 14f, MUTED), row))
        yes.visibility = View.INVISIBLE
        val pause = text("Take a breath…", 14f, MUTED)
        views.add(pause)
        views.add(yes)
        show(pkg, "🤔", views)
        val shown = overlay
        handler.postDelayed({
            if (overlay === shown) { pause.visibility = View.GONE; yes.visibility = View.VISIBLE }
        }, 3000)
    }

    private fun showBlocked(pkg: String, config: org.json.JSONObject) {
        val perDay = config.optInt("emergencyPerDay", 3)
        val mins = config.optInt("emergencyMin", 5)
        val remaining = perDay - store.count("emergency")
        val views = mutableListOf<View>(
            text("Time's up for ${label(pkg)}", 24f, Color.WHITE),
            text("You've used today's limit. It resets at midnight.", 14f, MUTED),
            button("Take me back", true) { leave() },
        )
        if (remaining > 0) {
            val reasons = column(listOf("Work", "Family", "Health", "Urgent message").map { reason ->
                button(reason, false) {
                    store.startEmergency(pkg, System.currentTimeMillis() + mins * 60_000L, reason)
                    allowedUntil[pkg] = System.currentTimeMillis() + mins * 60_000L
                    hide()
                }
            })
            reasons.visibility = View.GONE
            lateinit var open: TextView
            open = button("Emergency: +$mins min ($remaining left today)", false) {
                open.visibility = View.GONE
                reasons.visibility = View.VISIBLE
            }
            views.add(open)
            views.add(reasons)
        } else {
            views.add(text("No emergency passes left today. Calls and SMS still work.", 14f, MUTED))
        }
        show(pkg, "⛔", views)
    }

    private fun showFocus(pkg: String, left: Long) = show(
        pkg, "🔥", listOf(
            text("Focus session running", 24f, Color.WHITE),
            text("${minutes(left)} min to go. ${label(pkg)} can wait.", 14f, MUTED),
            button("Back to focus", true) { leave() },
        )
    )

    private fun leave() {
        store.bump("resisted")
        hide()
        current = ""
        performGlobalAction(GLOBAL_ACTION_HOME)
    }

    // ---------- Overlay plumbing ----------

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun text(value: String, size: Float, color: Int) = TextView(this).apply {
        text = value
        textSize = size
        setTextColor(color)
        gravity = Gravity.CENTER
        setPadding(0, dp(8), 0, dp(8))
    }

    private fun button(value: String, primary: Boolean, action: () -> Unit) = text(value, 16f, Color.WHITE).apply {
        setPadding(dp(8), dp(15), dp(8), dp(15))
        background = GradientDrawable().apply {
            cornerRadius = dp(16).toFloat()
            setColor(Color.parseColor(if (primary) "#7C4DFF" else "#221E40"))
        }
        isClickable = true
        setOnClickListener { action() }
    }

    private fun column(views: List<View>) = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        views.forEach { v ->
            addView(v, LinearLayout.LayoutParams(-1, -2).apply { setMargins(0, dp(6), 0, dp(6)) })
        }
    }

    private fun show(pkg: String, emoji: String, views: List<View>) {
        hide()
        val body = column(listOf<View>(text(emoji, 56f, Color.WHITE)) + views)
        body.setPadding(dp(28), dp(40), dp(28), dp(40))
        val root = object : ScrollView(this) {
            override fun dispatchKeyEvent(e: KeyEvent): Boolean {
                if (e.keyCode != KeyEvent.KEYCODE_BACK) return super.dispatchKeyEvent(e)
                if (e.action == KeyEvent.ACTION_UP) leave()
                return true
            }
        }
        root.isFillViewport = true
        root.setBackgroundColor(Color.parseColor("#0F0D22"))
        body.gravity = Gravity.CENTER
        root.addView(body)
        val params = WindowManager.LayoutParams(
            -1, -1, WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, PixelFormat.OPAQUE
        )
        (getSystemService(WINDOW_SERVICE) as WindowManager).addView(root, params)
        overlay = root
        overlayFor = pkg
        // Pause whatever is playing behind the overlay.
        val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            .build()
        (getSystemService(AUDIO_SERVICE) as AudioManager).requestAudioFocus(request)
        audioFocus = request
    }

    private fun hide() {
        overlay?.let { (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(it) }
        overlay = null
        overlayFor = ""
        audioFocus?.let { (getSystemService(AUDIO_SERVICE) as AudioManager).abandonAudioFocusRequest(it) }
        audioFocus = null
    }

    companion object {
        private const val GRACE_MS = 5000L
        private val MUTED = Color.parseColor("#A9A4CC")
    }
}
