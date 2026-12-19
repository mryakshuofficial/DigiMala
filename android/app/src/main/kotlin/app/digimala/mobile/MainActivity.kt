package app.digimala.mobile

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.webkit.MimeTypeMap
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingAudioPickResult: MethodChannel.Result? = null
    private var deepLinkChannel: MethodChannel? = null
    private var initialDeepLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialDeepLink = intent?.dataString
        deepLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.digimala.mobile/deep_link",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        val link = initialDeepLink
                        initialDeepLink = null
                        result.success(link)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.digimala.mobile/haptics",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "light" -> {
                    vibrate(durationMs = 18, amplitude = 45)
                    result.success(null)
                }
                "medium" -> {
                    vibrate(durationMs = 28, amplitude = 80)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.digimala.mobile/share",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "text" -> {
                    shareText(call.arguments as? String)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.digimala.mobile/file_picker",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickAudio" -> pickAudio(result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.digimala.mobile/fingerprint_mala",
        ).also { channel ->
            FingerprintMalaBridge.channel = channel
        }.setMethodCallHandler { call, result ->
            when (call.method) {
                "capability" -> result.success(fingerprintCapability())
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = intent.dataString
        if (!link.isNullOrBlank()) {
            deepLinkChannel?.invokeMethod("onLink", link)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        FingerprintMalaBridge.channel = null
        deepLinkChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != AUDIO_PICK_REQUEST) return
        val result = pendingAudioPickResult ?: return
        pendingAudioPickResult = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return
        }
        try {
            result.success(copyAudioToAppStorage(data.data!!))
        } catch (error: Exception) {
            result.error("audio_copy_failed", error.message, null)
        }
    }

    private fun shareText(text: String?) {
        if (text.isNullOrBlank()) return
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        startActivity(Intent.createChooser(intent, "DigiMala"))
    }

    private fun pickAudio(result: MethodChannel.Result) {
        if (pendingAudioPickResult != null) {
            result.error("picker_active", "Audio picker is already open.", null)
            return
        }
        pendingAudioPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
        }
        try {
            startActivityForResult(intent, AUDIO_PICK_REQUEST)
        } catch (error: Exception) {
            pendingAudioPickResult = null
            result.error("picker_unavailable", error.message, null)
        }
    }

    private fun copyAudioToAppStorage(uri: Uri): String {
        val directory = File(filesDir, "library_audio")
        if (!directory.exists()) directory.mkdirs()
        val extension = audioExtension(uri)
        val target = File(directory, "audio_${System.currentTimeMillis()}.$extension")
        contentResolver.openInputStream(uri).use { input ->
            if (input == null) error("Unable to open audio")
            target.outputStream().use { output -> input.copyTo(output) }
        }
        return target.absolutePath
    }

    private fun audioExtension(uri: Uri): String {
        val fromType = MimeTypeMap.getSingleton()
            .getExtensionFromMimeType(contentResolver.getType(uri))
        if (!fromType.isNullOrBlank()) return fromType
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val name = cursor.getString(0)
                    val dot = name.lastIndexOf('.')
                    if (dot != -1 && dot < name.length - 1) {
                        return name.substring(dot + 1).take(8)
                    }
                }
            }
        return "mp3"
    }

    private fun vibrate(durationMs: Long, amplitude: Int) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(durationMs, amplitude))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(durationMs)
        }
    }

    private fun fingerprintCapability(): Map<String, Any?> {
        val hardwareAvailable = packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)
        val accessibilityEnabled = FingerprintMalaBridge.isServiceEnabled(this)
        val gestureKnown = FingerprintMalaBridge.gestureSupportKnown
        val gestureSupported = FingerprintMalaBridge.gestureDetectionAvailable
        val apiCanRequestGestures = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
        val reason = when {
            !hardwareAvailable -> "fingerprint_sensor_missing"
            !apiCanRequestGestures -> "android_version_too_old"
            !accessibilityEnabled -> "accessibility_required"
            gestureKnown && !gestureSupported -> "fingerprint_gesture_not_exposed"
            gestureSupported -> null
            else -> "fingerprint_gesture_unknown_until_accessibility_enabled"
        }
        return mapOf(
            "supported" to gestureSupported,
            "fingerprintSensorAvailable" to hardwareAvailable,
            "swipeGestureSupported" to gestureSupported,
            "gestureSupportKnown" to gestureKnown,
            "accessibilityEnabled" to accessibilityEnabled,
            "requiresAccessibility" to (hardwareAvailable && apiCanRequestGestures && !accessibilityEnabled),
            "androidSdk" to Build.VERSION.SDK_INT,
            "reason" to reason,
        )
    }

    companion object {
        private const val AUDIO_PICK_REQUEST = 42017
    }
}
