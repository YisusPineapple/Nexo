package io.github.yisus.nexo

import android.app.ActivityManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.media.MediaCodecList
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {

    companion object {
        private const val DIAGNOSTICS_CHANNEL =
            "io.github.yisus.nexo/notification_diagnostics"
        private const val PERF_CHANNEL =
            "io.github.yisus.nexo/performance_metrics"
        private const val AUDIO_CAPABILITIES_CHANNEL =
            "io.github.yisus.nexo/audio_capabilities"
        private const val WAKELOCK_CHANNEL =
            "io.github.yisus.nexo/screen_wakelock"
        // Must match AudioServiceConfig.androidNotificationChannelId in lib/main.dart (v7)
        // so Notification Diagnostics inspects the active channel without orphaning user settings.
        private const val AUDIO_CHANNEL_ID =
            "io.github.yisus.nexo.channel.audio.v7"
    }

    private val audioProbeExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val supportedAudioMimeTypes: Set<String> by lazy {
        val mimes = HashSet<String>()
        val codecList = MediaCodecList(MediaCodecList.ALL_CODECS)
        for (info in codecList.codecInfos) {
            if (info.isEncoder) {
                continue
            }
            for (type in info.supportedTypes) {
                if (type.startsWith("audio/", ignoreCase = true)) {
                    mimes.add(type.lowercase())
                }
            }
        }
        mimes
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    override fun onDestroy() {
        audioProbeExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Nexo Music Playback"
            val descriptionText = "Media playback controls"
            val importance = NotificationManager.IMPORTANCE_DEFAULT
            val channel = NotificationChannel(AUDIO_CHANNEL_ID, name, importance).apply {
                description = descriptionText
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setSound(null, null)
                enableVibration(false)
                vibrationPattern = longArrayOf(0)
            }
            val notificationManager: NotificationManager =
                getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIAGNOSTICS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNotificationDiagnostics" -> result.success(collectDiagnostics())
                    "openAutostartSettings" -> result.success(openAutostartSettings())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPerformanceMetrics" -> result.success(collectPerformanceMetrics())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CAPABILITIES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getUnsupportedAudioFormats" -> result.success(getUnsupportedAudioFormats())
                    "isAudioTrackSupported" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.success(true)
                        } else {
                            audioProbeExecutor.execute {
                                val supported = isAudioTrackSupported(path)
                                mainHandler.post {
                                    result.success(supported)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WAKELOCK_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        mainHandler.post {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getUnsupportedAudioFormats(): List<String> {
        val unsupported = mutableListOf<String>()
        if (!hasAudioDecoder(listOf("audio/eac3", "audio/eac3-joc"))) {
            unsupported.add("eac3")
        }
        if (!hasAudioDecoder(listOf("audio/ac4"))) {
            unsupported.add("ac4")
        }
        return unsupported
    }

    private fun isAudioTrackSupported(filePath: String): Boolean {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(filePath)
            val trackCount = extractor.trackCount
            for (i in 0 until trackCount) {
                val format = extractor.getTrackFormat(i)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("audio/")) {
                    if (!hasAudioDecoder(listOf(mime))) {
                        return false
                    }
                }
            }
            return true
        } catch (e: Exception) {
            return true
        } finally {
            try {
                extractor.release()
            } catch (_: Exception) {}
        }
    }

    private fun hasAudioDecoder(mimeTypes: List<String>): Boolean {
        return mimeTypes.any { supportedAudioMimeTypes.contains(it.lowercase()) }
    }

    private fun collectPerformanceMetrics(): Map<String, Any?> {
        val debugMem = android.os.Debug.MemoryInfo()
        android.os.Debug.getMemoryInfo(debugMem)

        val am = getSystemService(ACTIVITY_SERVICE) as ActivityManager
        val sysMem = ActivityManager.MemoryInfo()
        am.getMemoryInfo(sysMem)

        val cpuMs: Long? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            android.os.Process.getElapsedCpuTime()
        } else {
            null
        }

        return mapOf(
            "totalPssKb" to debugMem.totalPss,
            "dalvikPssKb" to debugMem.dalvikPss,
            "nativePssKb" to debugMem.nativePss,
            "availMemBytes" to sysMem.availMem,
            "totalMemBytes" to sysMem.totalMem,
            "lowMemory" to sysMem.lowMemory,
            "processCpuTimeMs" to cpuMs,
        )
    }

    private fun openAutostartSettings(): Boolean {
        try {
            val intent = Intent()
            intent.setClassName("com.transsion.phonemanager", "com.transsion.phonemanager.MainActivity")
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            return true
        } catch (e: Exception) {
            try {
                val intent = packageManager.getLaunchIntentForPackage("com.transsion.phonemanager")
                if (intent != null) {
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    return true
                }
            } catch (e2: Exception) {
                // Ignore and proceed to fallback
            }

            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                intent.data = Uri.parse("package:$packageName")
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (e3: Exception) {
                return false
            }
        }
        return false
    }

    private fun collectDiagnostics(): Map<String, Any?> {
        val notificationManagerCompat = NotificationManagerCompat.from(this)
        val appLevelEnabled = notificationManagerCompat.areNotificationsEnabled()

        var channelExists = false
        var channelImportanceValue: Int? = null
        var channelImportanceLabel = "unknown"
        var activeCountTotal = 0
        var hasAudioChannelNotification = false

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val channel = nm.getNotificationChannel(AUDIO_CHANNEL_ID)
            if (channel != null) {
                channelExists = true
                channelImportanceValue = channel.importance
                channelImportanceLabel = importanceToLabel(channel.importance)
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val active = nm.activeNotifications
            activeCountTotal = active.size
            hasAudioChannelNotification =
                active.any { it.notification.channelId == AUDIO_CHANNEL_ID }
        }

        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "appLevelNotificationsEnabled" to appLevelEnabled,
            "channelId" to AUDIO_CHANNEL_ID,
            "channelExists" to channelExists,
            "channelImportanceValue" to channelImportanceValue,
            "channelImportanceLabel" to channelImportanceLabel,
            "activeNotificationCountTotal" to activeCountTotal,
            "hasActiveAudioChannelNotification" to hasAudioChannelNotification,
        )
    }

    private fun importanceToLabel(importance: Int): String {
        return when (importance) {
            NotificationManager.IMPORTANCE_NONE -> "NONE (blocked by system)"
            NotificationManager.IMPORTANCE_MIN -> "MIN"
            NotificationManager.IMPORTANCE_LOW -> "LOW"
            NotificationManager.IMPORTANCE_DEFAULT -> "DEFAULT"
            NotificationManager.IMPORTANCE_HIGH -> "HIGH"
            NotificationManager.IMPORTANCE_MAX -> "MAX"
            else -> "UNSPECIFIED ($importance)"
        }
    }
}