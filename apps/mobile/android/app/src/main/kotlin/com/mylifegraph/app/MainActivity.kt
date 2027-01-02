package com.mylifegraph.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var healthConnectBridge: HealthConnectBridge? = null
    private var pushBridge: PushBridge? = null
    private var blockingBridge: BlockingBridge? = null
    private val emergencyRequest = BlockingPendingRequest<MethodChannel.Result>()

    @Deprecated("FlutterActivity result integration")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (requestCode != EMERGENCY_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val callback = emergencyRequest.take() ?: return
        runCatching { FocusProtectionManager(applicationContext).readStatus() }
            .onSuccess { callback.success(it) }
            .onFailure { callback.error("focus_protection_error", "Could not read protection.", null) }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        healthConnectBridge?.onPermissionResult(requestCode)
        pushBridge?.onPermissionResult(requestCode)
        blockingBridge?.permissionResult(requestCode)
        if (requestCode == FocusTimerNotifications.PERMISSION_REQUEST) runCatching { FocusTimerNotifications.sync(this) }
    }

    override fun onDestroy() {
        emergencyRequest.take()?.error("cancelled", "Release cancelled.", null)
        blockingBridge?.dispose()
        blockingBridge = null
        healthConnectBridge?.dispose()
        healthConnectBridge = null
        pushBridge?.dispose()
        pushBridge = null
        super.onDestroy()
    }
    override fun onResume() {
        super.onResume()
        blockingBridge?.resumed()
        BlockingTimerNotifications.sync(applicationContext)
        FocusBlockAccessibilityService.onAppResumed(applicationContext)
        PushBridge.captureIntent(this, intent)
        FocusTimerNotifications.captureIntent(this, intent)
        runCatching { FocusTimerNotifications.sync(this) }
        if (PhoneLockStore(this).active()) PhoneLockActivity.open(this)
        else FocusTimerNotifications.askPending(this)
    }

    override fun onPause() {
        blockingBridge?.paused()
        super.onPause()
    }

    override fun onStop() {
        blockingBridge?.stopped()
        super.onStop()
    }

    override fun onUserLeaveHint() {
        blockingBridge?.stopped()
        super.onUserLeaveHint()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        blockingBridge?.windowFocusChanged(hasFocus)
        if (hasFocus) FocusTimerNotifications.askPending(this)
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        PushBridge.captureIntent(this, intent)
        FocusTimerNotifications.captureIntent(this, intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            BlockingPreviewFactory.VIEW_TYPE, BlockingPreviewFactory(),
        )
        blockingBridge = BlockingBridge(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BlockingBridge.CHANNEL)
            .setMethodCallHandler { call, result -> blockingBridge?.handle(call, result) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mylifegraph.app/updates")
            .setMethodCallHandler { call, result ->
                if (call.method != "installedVersion") {
                    result.notImplemented()
                } else {
                    try {
                        result.success(AppUpdateBridge.installedVersion(applicationContext))
                    } catch (_: Exception) {
                        result.error("version_unavailable", "Installed version unavailable", null)
                    }
                }
            }
        pushBridge = PushBridge(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PushBridge.CHANNEL)
            .setMethodCallHandler { call, result -> pushBridge?.handle(call, result) }
        healthConnectBridge = HealthConnectBridge(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HealthConnectBridge.CHANNEL)
            .setMethodCallHandler { call, result -> healthConnectBridge?.handle(call, result) }
        val manager = FocusProtectionManager(applicationContext)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "readStatus" -> result.success(manager.readStatus())
                    "listLaunchableApps" -> result.success(manager.listLaunchableApps())
                    "saveConfiguration" -> result.success(
                        manager.saveConfiguration(requireArguments(call.arguments)),
                    )
                    "openAccessibilitySettings" -> {
                        manager.openAccessibilitySettings()
                        result.success(null)
                    }
                    "openBlockingTimerSettings" -> {
                        BlockingTimerNotifications.openSettings(this)
                        result.success(null)
                    }
                    "openNotificationPolicySettings" -> {
                        manager.openNotificationPolicySettings()
                        result.success(null)
                    }
                    "activateOpenEndLease" -> result.success(manager.activateLease(requireArguments(call.arguments), openEnded = true))
                    "activateLease" -> result.success(
                        manager.activateLease(requireArguments(call.arguments)),
                    )
                    "deactivateLease" -> result.success(
                        manager.deactivateLease(requireSessionId(call.arguments)),
                    )
                    "emergencyRelease" -> {
                        val sessionId = requireSessionId(call.arguments)
                        check(manager.activeLease()?.sessionId == sessionId) { "Focus changed." }
                        emergencyRequest.launch(result) {
                            startActivityForResult(EmergencyReleaseActivity.intent(this, null, sessionId), EMERGENCY_REQUEST)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Throwable) {
                result.error(
                    "focus_protection_error",
                    error.message ?: "Android Focus protection failed.",
                    null,
                )
            }
        }
    }

    private fun requireArguments(value: Any?): Map<*, *> =
        value as? Map<*, *> ?: throw IllegalArgumentException("Missing arguments.")

    private fun requireSessionId(value: Any?): String {
        val arguments = requireArguments(value)
        return arguments["sessionId"] as? String
            ?: throw IllegalArgumentException("Missing session id.")
    }

    companion object {
        private const val EMERGENCY_REQUEST = 4824
        private const val CHANNEL_NAME = "com.mylifegraph.app/focus_protection"
    }
}
