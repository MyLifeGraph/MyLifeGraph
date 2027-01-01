package com.mylifegraph.app

import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.Button

/** Both the Focus dialog and app overlay require the original hold and a separate confirmation. */
internal class EmergencyHold(
    private val button: Button,
    private val attempt: EmergencyAttempt,
    private val confirm: () -> Unit,
) : View.OnAttachStateChangeListener {
    private var confirmationPress = false
    private val arm = Runnable {
        if (button.isShown && button.isEnabled && attempt.armHold(SystemClock.elapsedRealtime())) {
            button.text = "Confirm emergency release"
            button.contentDescription = "Emergency release ready. Activate again to confirm."
            button.announceForAccessibility(button.contentDescription)
        } else cancel()
    }

    init {
        require(attempt.method.hold)
        button.isLongClickable = false
        button.addOnAttachStateChangeListener(this)
        cancel()
        button.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    confirmationPress = attempt.armed
                    if (!confirmationPress) begin()
                }
                MotionEvent.ACTION_UP -> {
                    if (confirmationPress) button.performClick()
                    else if (!attempt.armed) cancel()
                    confirmationPress = false
                }
                MotionEvent.ACTION_CANCEL, MotionEvent.ACTION_POINTER_DOWN -> cancel()
            }
            true
        }
        button.setOnClickListener {
            if (!button.isShown || !button.isEnabled) return@setOnClickListener
            // Accessibility ACTION_CLICK starts the countdown, then needs another action once armed.
            if (attempt.armed) confirm() else begin()
        }
    }

    private fun begin() {
        if (!attempt.startHold(SystemClock.elapsedRealtime())) return
        button.text = "Keep holding for 5 seconds"
        button.announceForAccessibility("Emergency release countdown started. Confirm after five seconds.")
        button.postDelayed(arm, attempt.method.seconds * 1000L)
    }

    fun cancel() {
        button.removeCallbacks(arm)
        attempt.reset()
        confirmationPress = false
        button.text = attempt.method.label
        button.contentDescription = "Emergency release. Press and hold for five seconds, then activate again to confirm."
    }

    override fun onViewDetachedFromWindow(v: View) = cancel()
    override fun onViewAttachedToWindow(v: View) = Unit
}
