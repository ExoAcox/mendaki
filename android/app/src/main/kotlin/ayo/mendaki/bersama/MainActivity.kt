package ayo.mendaki.bersama

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val ENGINE_ID = "mendaki_main_engine"
        const val DOWNLOAD_FG_CHANNEL = "ayo.mendaki.bersama/download_fg"
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        val existing = cache.get(ENGINE_ID)
        if (existing != null) {
            return existing
        }

        val appContext = context.applicationContext
        val engine = FlutterEngine(appContext)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )
        registerChannels(appContext, engine)
        cache.put(ENGINE_ID, engine)
        return engine
    }

    override fun shouldDestroyEngineWithHost(): Boolean = false

    private fun registerChannels(appContext: Context, engine: FlutterEngine) {
        MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "ayo.mendaki.bersama/settings"
        ).setMethodCallHandler { call, result ->
            if (call.method == "openNotificationSettings") {
                openNotificationSettings(appContext)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            engine.dartExecutor.binaryMessenger,
            DOWNLOAD_FG_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start", "update" -> {
                    val title = call.argument<String>("title") ?: "Mengunduh data gunung..."
                    val body = call.argument<String>("body") ?: "Unduhan berjalan di latar belakang..."
                    val progress = call.argument<Int>("progress") ?: 0
                    val indeterminate = call.argument<Boolean>("indeterminate") ?: (call.method == "start")
                    val actionId = call.argument<String>("actionId") ?: ""
                    val intent = Intent(appContext, DownloadForegroundService::class.java).apply {
                        putExtra(DownloadForegroundService.EXTRA_TITLE, title)
                        putExtra(DownloadForegroundService.EXTRA_BODY, body)
                        putExtra(DownloadForegroundService.EXTRA_PROGRESS, progress)
                        putExtra(DownloadForegroundService.EXTRA_INDETERMINATE, indeterminate)
                        putExtra(DownloadForegroundService.EXTRA_ACTION_ID, actionId)
                    }
                    if (call.method == "start") {
                        ContextCompat.startForegroundService(appContext, intent)
                    } else {
                        appContext.startService(intent)
                    }
                    result.success(null)
                }
                "stop" -> {
                    appContext.stopService(Intent(appContext, DownloadForegroundService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openNotificationSettings(appContext: Context) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, appContext.packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${appContext.packageName}")
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            appContext.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${appContext.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            appContext.startActivity(fallback)
        }
    }
}
