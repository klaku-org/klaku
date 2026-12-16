package org.klaku.files

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** The app, and the little of Android it needs that Dart cannot reach: where
 *  its folders are, the user's leave to use shared storage, and handing a
 *  file to the app made for it. */
class MainActivity : FlutterActivity() {
    /** The ask waiting on the permission dialog, before Android 11. */
    private var asking: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.files/android")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "dirs" -> result.success(
                        mapOf(
                            "app" to filesDir.path,
                            // Deprecated for scoped storage; with all-files
                            // access it is the folder the user calls storage.
                            @Suppress("DEPRECATION")
                            "shared" to Environment.getExternalStorageDirectory().path,
                        )
                    )
                    "hasAllFilesAccess" -> result.success(hasAccess())
                    "askAllFilesAccess" -> ask(result)
                    "open" -> open(call.argument<String>("path")!!, result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Hands the file at [path] to the app made for it, through
     *  [OpenProvider], which lets that app read it alone. */
    private fun open(path: String, result: MethodChannel.Result) {
        val file = File(path)
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(OpenProvider.uriFor(file), OpenProvider.typeOf(file))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("none", "No app opens ${file.name}", null)
        }
    }

    private fun hasAccess(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Environment.isExternalStorageManager()
        } else {
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }

    /** From Android 11, a page in Settings, whose answer Dart reads on
     *  resuming; before it, a dialog, answered here. */
    private fun ask(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:$packageName"))
            )
            result.success(null)
            return
        }
        asking?.success(null)
        asking = result
        requestPermissions(
            arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE, Manifest.permission.READ_EXTERNAL_STORAGE),
            storageRequest,
        )
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != storageRequest) return
        asking?.success(null)
        asking = null
    }

    private companion object {
        const val storageRequest = 1
    }
}
