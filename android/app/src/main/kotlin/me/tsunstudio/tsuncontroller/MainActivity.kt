package me.tsunstudio.tsuncontroller

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Tiny bridge for the update checker, so it needs no extra
        // dependencies: report the installed version + supported ABIs,
        // and open the GitHub release APK in the browser.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tsun/updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.success(false)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                result.success(true)
                            } catch (e: ActivityNotFoundException) {
                                // No browser/handler enabled: tell Dart so
                                // it can offer the link for manual copy.
                                result.success(false)
                            }
                        }
                    }
                    "getVersion" -> {
                        val info = if (Build.VERSION.SDK_INT >= 33) {
                            packageManager.getPackageInfo(
                                packageName, PackageManager.PackageInfoFlags.of(0))
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        result.success(mapOf(
                            "versionName" to (info.versionName ?: ""),
                            "versionCode" to info.longVersionCode,
                        ))
                    }
                    "supportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    else -> result.notImplemented()
                }
            }
    }
}
