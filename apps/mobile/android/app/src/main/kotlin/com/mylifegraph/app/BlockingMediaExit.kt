package com.mylifegraph.app

/**
 * One attempt per denied foreground visit. Only window-state events identify a
 * window. A cached UsageEvents package alone must never navigate the device.
 */
internal class BlockingMediaExit {
    private var foreground: String? = null
    private var windowId = -1
    private var handled = false
    private var pending: Request? = null

    fun observe(pkg: String?, id: Int = -1) {
        if (pkg != foreground) handled = false
        if (pkg != foreground || id != windowId) pending = null
        foreground = pkg
        windowId = id
    }

    fun cancel() {
        handled = false
        pending = null
    }

    fun next(blocked: String?, homes: Set<String>): Request? {
        if (handled || pending != null || blocked.isNullOrBlank() || blocked != foreground ||
            windowId < 0 || blocked in homes) return null
        return Request(blocked, windowId).also { pending = it }
    }

    class Request(val pkg: String, val id: Int)

    fun runIfCurrent(
        request: Request,
        current: String?,
        eligible: () -> Boolean,
        topApplication: () -> Int?,
        pausePackage: (String) -> Unit,
        background: () -> Unit,
    ) {
        if (request !== pending) return
        pending = null
        if (request.pkg != current || !eligible() || topApplication() != request.id) return
        handled = true
        // A missing/unsupported media receiver must not prevent normal app exit.
        runCatching { pausePackage(request.pkg) }
        runCatching { background() }
    }
}
