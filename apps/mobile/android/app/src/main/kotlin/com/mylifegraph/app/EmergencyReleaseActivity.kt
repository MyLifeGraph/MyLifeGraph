package com.mylifegraph.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.nfc.NfcAdapter
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.security.MessageDigest

/** Only this non-exported, foreground Activity can supply an emergency NFC proof. */
class EmergencyReleaseActivity : Activity() {
    private val plans by lazy { BlockingPlans(applicationContext) }
    private val manager by lazy { FocusProtectionManager(applicationContext) }
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var attempt: EmergencyAttempt
    private lateinit var confirm: Button
    private lateinit var feedback: TextView
    private var hold: EmergencyHold? = null
    private var reading = false
    private var generation = 0
    private fun now() = SystemClock.elapsedRealtime()
    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()
    private fun shape(color: String) = GradientDrawable().apply {
        setColor(Color.parseColor(color))
        cornerRadius = dp(22).toFloat()
    }
    private fun valid() = !isFinishing && !isDestroyed &&
        !getSystemService(KeyguardManager::class.java).isKeyguardLocked &&
        !plans.strict().optBoolean("enabled") && !PhoneLockStore(this).active() &&
        attempt.matches(plans.emergency(), plans.revision(), manager.activeLease()?.sessionId) &&
        (attempt.app?.let(manager::shouldBlock) ?: true)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        attempt = EmergencyAttempt(plans.emergency(), intent.getLongExtra("revision", -1),
            intent.getStringExtra("session"), intent.getStringExtra("app"))
        if (!valid()) { finish(); return }
        window.setBackgroundDrawable(shape("#191D2A"))
        setFinishOnTouchOutside(false)
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20),dp(20),dp(20),dp(12))
        }
        fun label(value: String, size: Float) = TextView(this).apply {
            text = value
            textSize = size
            setTextColor(Color.parseColor("#E2E7F5"))
            setPadding(0,0,0,dp(12))
            box.addView(this)
        }
        label("Emergency release", 21f)
        label(if (attempt.app == null || manager.blockingMode() == "focus")
            "Focus keeps running without protection." else "Turns off app and website blocking.", 15f)
        if (attempt.method.conditions.isNotEmpty()) label(attempt.method.conditions, 15f)
        feedback = label("", 14f)
        confirm = Button(this).apply {
            isAllCaps = false
            isEnabled = false
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            background = shape("#434F74")
        }
        if (attempt.method.hold) hold = EmergencyHold(confirm, attempt, ::confirmRelease)
        else confirm.setOnClickListener { confirmRelease() }
        box.addView(confirm)
        box.addView(Button(this).apply {
            isAllCaps = false
            text = "Keep protection"
            background = shape("#191D2A")
            setTextColor(Color.parseColor("#BCCCF7"))
            setOnClickListener { finish() }
        })
        setContentView(ScrollView(this).apply { addView(box) })
        window.setLayout(minOf(resources.displayMetrics.widthPixels - dp(36), dp(420)),
            ViewGroup.LayoutParams.WRAP_CONTENT)
    }

    private fun confirmRelease() {
        if (!valid() || !hasWindowFocus()) { finish(); return }
        runCatching { manager.confirmEmergency(attempt) }
            .onSuccess {
                setResult(RESULT_OK)
                if (attempt.app != null) runCatching {
                    startActivity(Intent(this, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP))
                }
                finish()
            }.onFailure {
                hold?.cancel()
                feedback.text = "Check your conditions and try again."
            }
    }

    override fun onResume() {
        super.onResume()
        if (!valid()) { finish(); return }
        FocusBlockAccessibilityService.onEmergencyResumed(applicationContext, attempt.app)
        if (attempt.method.hold) confirm.isEnabled = true
        attempt.begin(now())
        handler.post(tick)
    }

    private val tick = object : Runnable {
        override fun run() {
            if (!valid()) { finish(); return }
            if (attempt.method.hold) {
                handler.postDelayed(this, 500)
                return
            }
            val left = attempt.remaining(now())
            if (left == 0L && attempt.method.nfc && !reading && attempt.proof(now()) == null) readTag()
            val ready = left == 0L && plans.releaseReady(attempt.method, left, attempt.proof(now()))
            confirm.isEnabled = ready
            confirm.alpha = if (ready) 1f else .6f
            confirm.text = if (left > 0) "Confirm in ${(left + 999) / 1000}s" else "Confirm release"
            if (ready) feedback.text = "Ready"
            else if (feedback.text == "Ready") feedback.text = ""
            handler.postDelayed(this, 500)
        }
    }

    private fun readTag() {
        reading = true
        val adapter = runCatching { NfcAdapter.getDefaultAdapter(this) }.getOrNull()
        if (adapter?.isEnabled != true) { feedback.text = "Turn on NFC and try again."; return }
        val visit = ++generation
        feedback.text = "Hold your chip nearby"
        runCatching {
            adapter.enableReaderMode(this, { tag -> handler.post {
                if (visit != generation || !valid() || !hasWindowFocus() || tag.id == null || tag.id.isEmpty()) return@post
                val hash = MessageDigest.getInstance("SHA-256").digest(tag.id).joinToString("") { "%02x".format(it) }
                if (!plans.acceptsTag(hash)) { feedback.text = "Use a saved chip"; return@post }
                // Retain the contact until removal. A held chip cannot refresh its own proof.
                if (!runCatching { adapter.ignore(tag, 500, null, handler) }.getOrDefault(false)) {
                    feedback.text = "Remove the chip and try again."
                    return@post
                }
                attempt.scan(hash, now())
                feedback.text = "Chip recognized"
                handler.removeCallbacks(tick)
                handler.post(tick)
            } }, NfcAdapter.FLAG_READER_NFC_A or NfcAdapter.FLAG_READER_NFC_B or
                NfcAdapter.FLAG_READER_NFC_F or NfcAdapter.FLAG_READER_NFC_V or
                NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK, null)
        }.onFailure { feedback.text = "NFC unavailable. Try again." }
    }

    override fun onPause() {
        generation++
        handler.removeCallbacksAndMessages(null)
        if (reading) runCatching { NfcAdapter.getDefaultAdapter(this)?.disableReaderMode(this) }
        reading = false
        hold?.cancel()
        if (::attempt.isInitialized) {
            attempt.reset()
            FocusBlockAccessibilityService.onEmergencyPaused(attempt.app)
        }
        if (::confirm.isInitialized) confirm.isEnabled = false
        super.onPause()
    }

    companion object {
        fun intent(context: Context, app: String?, session: String?) =
            Intent(context, EmergencyReleaseActivity::class.java)
                .putExtra("app", app).putExtra("session", session)
                .putExtra("revision", BlockingPlans(context).revision())
    }
}
