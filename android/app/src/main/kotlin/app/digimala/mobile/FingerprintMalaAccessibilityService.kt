package app.digimala.mobile

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.FingerprintGestureController
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.provider.Settings
import android.text.TextUtils
import android.view.accessibility.AccessibilityEvent
import io.flutter.plugin.common.MethodChannel

object FingerprintMalaBridge {
    var channel: MethodChannel? = null
    var gestureDetectionAvailable: Boolean = false
    var gestureSupportKnown: Boolean = false

    fun emitGesture(gesture: String) {
        channel?.invokeMethod("fingerprintGesture", mapOf("gesture" to gesture))
    }

    fun isServiceEnabled(context: Context): Boolean {
        val expected = ComponentName(
            context,
            FingerprintMalaAccessibilityService::class.java,
        ).flattenToString()
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabled)
        for (service in splitter) {
            if (service.equals(expected, ignoreCase = true)) return true
        }
        return false
    }
}

class FingerprintMalaAccessibilityService : AccessibilityService() {
    private var callback: FingerprintGestureController.FingerprintGestureCallback? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            FingerprintMalaBridge.gestureSupportKnown = true
            FingerprintMalaBridge.gestureDetectionAvailable = false
            return
        }

        val controller = fingerprintGestureController
        FingerprintMalaBridge.gestureSupportKnown = true
        FingerprintMalaBridge.gestureDetectionAvailable =
            controller?.isGestureDetectionAvailable == true

        if (FingerprintMalaBridge.gestureDetectionAvailable) {
            val gestureCallback = object : FingerprintGestureController.FingerprintGestureCallback() {
                override fun onGestureDetected(gesture: Int) {
                    val mapped = when (gesture) {
                        FingerprintGestureController.FINGERPRINT_GESTURE_SWIPE_DOWN ->
                            "swipe_down"
                        FingerprintGestureController.FINGERPRINT_GESTURE_SWIPE_UP ->
                            "swipe_up"
                        FingerprintGestureController.FINGERPRINT_GESTURE_SWIPE_LEFT ->
                            "swipe_left"
                        FingerprintGestureController.FINGERPRINT_GESTURE_SWIPE_RIGHT ->
                            "swipe_right"
                        else -> "unknown"
                    }
                    FingerprintMalaBridge.emitGesture(mapped)
                }
            }
            callback = gestureCallback
            controller?.registerFingerprintGestureCallback(gestureCallback, null)
        }
    }

    override fun onDestroy() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val controller = fingerprintGestureController
            callback?.let { controller?.unregisterFingerprintGestureCallback(it) }
        }
        callback = null
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // DigiMala does not inspect screen content, typed text, or other apps.
    }

    override fun onInterrupt() {
        // No speech/audio feedback is controlled by this service.
    }
}
