package com.mylifegraph.app

/** Finite, current-window-only navigation. No rule release or arbitrary URL. */
class BrowserNeutralization(val packageName: String, val target: String, val windowId: Int, private val startedAt: Long) {
    val host = target.substringBefore('/')
    enum class Action { FOCUS, REPLACE, SUBMIT, WAIT, COMPLETE, ABORT, OTHER_SITE }
    private var phase = Action.FOCUS
    fun expired(now: Long): Boolean = now < startedAt || now - startedAt >= 5000
    fun next(now: Long, currentPackage: String?, currentWindow: Int, eligible: Boolean,
        visible: Boolean, editable: Boolean, focused: Boolean, observedHost: String?,
        isBlank: Boolean, canSubmit: Boolean, emptyEditor: Boolean = false): Action {
        if (!eligible || currentPackage != packageName || currentWindow != windowId || !visible) return Action.ABORT
        // Different tabs can share a window ID. Never cover a new site with
        // the old block page while waiting for the address editor to respond.
        val sameTarget = observedHost != null && observedHost.substringBefore('/') == host &&
            BlockingDomains.matches(observedHost, target)
        if (observedHost != null && !sameTarget && (!(focused && editable) ||
                observedHost.substringBefore('/') == host)) return Action.OTHER_SITE
        if (expired(now)) return Action.ABORT
        return when (phase) {
            Action.FOCUS -> if (focused && editable || !sameTarget) Action.ABORT else Action.FOCUS
            Action.REPLACE -> if (!focused || !editable) Action.WAIT
                else if (!sameTarget && (!emptyEditor || '/' in target) || !canSubmit) Action.ABORT else Action.REPLACE
            Action.SUBMIT -> if (!focused || !editable || !isBlank || !canSubmit) Action.ABORT else Action.SUBMIT
            Action.WAIT -> if (isBlank && !(focused && editable)) Action.COMPLETE
                else if (observedHost != null && !sameTarget) Action.ABORT else Action.WAIT
            else -> Action.ABORT
        }
    }
    fun performed(action: Action, accepted: Boolean) {
        phase = if (!accepted) Action.ABORT else when (action) {
            Action.FOCUS -> Action.REPLACE
            Action.REPLACE -> Action.SUBMIT
            Action.SUBMIT -> Action.WAIT
            else -> Action.ABORT
        }
    }
}
