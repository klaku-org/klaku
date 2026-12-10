package org.klaku.launcher

import android.content.ComponentName
import android.content.Intent
import android.content.pm.LauncherApps
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.UserHandle
import android.os.SystemClock
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/** The home screen, and the little of Android it needs that Dart cannot
 *  reach: the apps there are to open and their icons, opening one, word
 *  when they change, the Home button pressed while home, and where to keep
 *  its file. */
class MainActivity : FlutterActivity() {
    /** When the activity was made, to say how long the first frame took. */
    private val made = SystemClock.uptimeMillis()

    /** Icons are drawn off the main thread: there may be a hundred apps. */
    private val work = Executors.newSingleThreadExecutor()

    /** To tell Dart of a Home press. */
    private var home: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.launcher/apps")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "apps" -> work.execute {
                        val apps = apps()
                        runOnUiThread { result.success(apps) }
                    }
                    "launch" -> {
                        launch(call.argument<String>("id")!!)
                        result.success(null)
                    }
                    "dir" -> result.success(filesDir.path)
                    "firstFrame" -> {
                        Log.i(TAG, "First frame ${SystemClock.uptimeMillis() - made} ms after the activity was made")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        home = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.launcher/home")
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.launcher/changes").setStreamHandler(Changes())
    }

    /** Home pressed with home already showing comes as a new intent; Dart
     *  goes back to start. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) home?.invokeMethod("pressed", null)
    }

    /** An event for Dart each time an app is installed, removed or updated,
     *  while Dart listens. */
    private inner class Changes : EventChannel.StreamHandler {
        private var callback: LauncherApps.Callback? = null

        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            val changed = { events.success(null) }
            callback = object : LauncherApps.Callback() {
                override fun onPackageAdded(packageName: String, user: UserHandle) = changed()
                override fun onPackageRemoved(packageName: String, user: UserHandle) = changed()
                override fun onPackageChanged(packageName: String, user: UserHandle) = changed()
                override fun onPackagesAvailable(packageNames: Array<out String>, user: UserHandle, replacing: Boolean) = changed()
                override fun onPackagesUnavailable(packageNames: Array<out String>, user: UserHandle, replacing: Boolean) = changed()
            }
            getSystemService(LauncherApps::class.java).registerCallback(callback, Handler(Looper.getMainLooper()))
        }

        override fun onCancel(arguments: Any?) {
            callback?.let { getSystemService(LauncherApps::class.java).unregisterCallback(it) }
            callback = null
        }
    }

    /** Every app with an activity to open, but this one: its name, what opens
     *  it, and its icon as a PNG, the one-colour layer where it has one. */
    private fun apps(): List<Map<String, Any>> {
        val launcher = getSystemService(LauncherApps::class.java)
        val metrics = resources.displayMetrics
        val side = (ICON_DP * metrics.density).toInt()
        var themed = 0
        val apps = launcher.getActivityList(null, Process.myUserHandle())
            .filter { it.componentName.packageName != packageName }
            .map { info ->
                val icon = info.getIcon(metrics.densityDpi)
                val monochrome = if (Build.VERSION.SDK_INT >= 33 && icon is AdaptiveIconDrawable) icon.monochrome else null
                if (monochrome != null) themed++
                mapOf(
                    "id" to info.componentName.flattenToString(),
                    "label" to info.label.toString(),
                    "icon" to png(monochrome ?: icon, side, layer = monochrome != null),
                    "themed" to (monochrome != null),
                )
            }
        Log.i(TAG, "${apps.size} apps, $themed with a one-colour icon")
        return apps
    }

    /** [drawable] drawn [side] pixels square. An adaptive icon's [layer] is
     *  108dp of which the middle 72dp shows, so it is drawn half as big again
     *  around the square, as the system crops it. */
    private fun png(drawable: Drawable, side: Int, layer: Boolean): ByteArray {
        val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        val bleed = if (layer) side / 4 else 0
        drawable.setBounds(-bleed, -bleed, side + bleed, side + bleed)
        drawable.draw(Canvas(bitmap))
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }

    private fun launch(id: String) {
        val component = ComponentName.unflattenFromString(id) ?: return
        getSystemService(LauncherApps::class.java).startMainActivity(component, Process.myUserHandle(), null, null)
    }

    private companion object {
        const val TAG = "KlakuLauncher"

        /** An icon's side: the largest a tile draws one, 40px, and some over. */
        const val ICON_DP = 48
    }
}
