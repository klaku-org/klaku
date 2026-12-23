package org.klaku.connect

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** The app as opened from the launcher: starts the service, if it is not
 *  running, and shows it. */
class MainActivity : FlutterActivity(), ServiceApi {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ServiceApi.setUp(flutterEngine.dartExecutor.binaryMessenger, this)
    }

    override fun start() {
        askToNotify()
        ConnectService.start(this)
    }

    /** The service runs without it, but its notification is only shown
     *  with it, from Android 13. */
    private fun askToNotify() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) return
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
    }
}
