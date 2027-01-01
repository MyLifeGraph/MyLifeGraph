package com.mylifegraph.app

import org.json.JSONObject

/** No enrollment secrets or Discipline proof can be passed via Customize. */
data class EmergencyMethod(
    val seconds: Int = 5, val power: Boolean = false,
    val wifi: Boolean = false, val nfc: Boolean = false,
) {
    init {
        require(seconds in setOf(0, 5, 10, 30, 60, 180, 300, 600, 900)) { "Invalid emergency wait." }
        require(seconds > 0 || power || wifi || nfc) { "Choose a wait or a condition." }
    }
    val hold get() = seconds == 5 && !power && !wifi && !nfc
    val label get() = if (hold) "Hold 5 seconds for emergency release" else "Emergency release"
    val conditions get() = listOfNotNull(
        if (power) "Charger connected" else null,
        if (wifi) "Saved Wi-Fi" else null,
        if (nfc) "Scan a saved NFC tag" else null,
    ).joinToString(" · ")

    companion object {
        fun from(data: JSONObject?): EmergencyMethod {
            if (data == null) return EmergencyMethod()
            require(data.get("waitSeconds") is Int && listOf("power", "wifi", "nfc").all { data.get(it) is Boolean })
            return EmergencyMethod(data.getInt("waitSeconds"), data.getBoolean("power"),
                data.getBoolean("wifi"), data.getBoolean("nfc"))
        }
    }
}

/** Per-visit proof. Never persisted, shared with Discipline or reused across sessions. */
class EmergencyAttempt(val method: EmergencyMethod, val revision: Long, val session: String?, val app: String?) {
    private var start: Long? = null
    private var tag: String? = null
    private var scannedAt = -1L
    private var gate: EmergencyReleaseGate? = null
    val armed get() = gate?.isArmed == true
    fun begin(now: Long) {
        if (!method.hold && start == null) start = now
    }
    fun startHold(now: Long): Boolean {
        if (!method.hold || gate != null) return false
        gate = EmergencyReleaseGate(method.seconds * 1000L).apply { start(now) }
        start = now
        return true
    }
    fun armHold(now: Long) = gate?.tryArm(now) == true
    fun consume(now: Long) {
        check(remaining(now) == 0L && (!method.hold || gate?.confirm() == true))
        reset()
    }
    fun reset() { gate = null; start = null; tag = null; scannedAt = -1 }
    fun remaining(now: Long): Long {
        val since = start ?: return Long.MAX_VALUE
        if (now < since) return Long.MAX_VALUE
        return (method.seconds * 1000L - (now - since)).coerceAtLeast(0)
    }
    fun scan(hash: String, now: Long) {
        check(method.nfc && remaining(now) == 0L)
        tag = hash
        scannedAt = now
    }
    fun proof(now: Long) = tag?.takeIf { now - scannedAt in 0L..60000L }
    fun matches(current: EmergencyMethod, version: Long, activeSession: String?) =
        method == current && revision == version && session == activeSession &&
            (!app.isNullOrBlank() || !session.isNullOrBlank())

    /** A Focus action may only suppress its own lease. Plan actions leave the lease and DND intact. */
    fun releasesFocus(blockingMode: String, appStillBlocked: Boolean): Boolean {
        if (app != null) check(appStillBlocked) { "Block ended." }
        val focus = app == null || blockingMode == "focus"
        if (focus) check(!session.isNullOrBlank()) { "Focus changed." }
        return focus
    }
}
