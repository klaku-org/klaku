package org.klaku.files

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.LauncherApps
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.UserHandle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

/** The file manager, and the little of Android it needs that Dart cannot
 *  reach: where its folders are, the user's leave to use shared storage,
 *  handing a file to the app made for it (a folder's being this one), and
 *  the folder it was opened at; and, for [HomeActivity], the
 *  apps there are to start and their icons, starting one, word when they
 *  change, and the Home button pressed while home. */
open class MainActivity : FlutterActivity() {
    /** The ask waiting on the permission dialog, before Android 11. */
    private var asking: MethodChannel.Result? = null

    /** Icons are drawn off the main thread: there may be a hundred apps. */
    private val work = Executors.newSingleThreadExecutor()

    /** To tell Dart of a Home press. */
    private var home: MethodChannel? = null

    /** To tell Dart of a folder to open, the file manager already running. */
    private var folders: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "org.klaku.files/android")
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
                    "folder" -> result.success(intent?.getStringExtra(FOLDER))
                    else -> result.notImplemented()
                }
            }
        MethodChannel(messenger, "org.klaku.files/apps")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "apps" -> work.execute {
                        val apps = apps()
                        runOnUiThread { result.success(apps) }
                    }
                    "launch" -> result.success(launch(call.argument<String>("id")!!))
                    else -> result.notImplemented()
                }
            }
        home = MethodChannel(messenger, "org.klaku.files/home")
        folders = MethodChannel(messenger, "org.klaku.files/folders")
        EventChannel(messenger, "org.klaku.files/apps/changes").setStreamHandler(Changes())
    }

    /** Home pressed with home already showing comes as a new intent; Dart
     *  goes back to the desktop. A folder opened with the file manager
     *  running comes as one too; Dart opens it in place of what was. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) home?.invokeMethod("pressed", null)
        intent.getStringExtra(FOLDER)?.let { folders?.invokeMethod("open", it) }
    }

    /** Hands the file at [path] to the app made for it, through
     *  [OpenProvider], which lets that app read it alone; a folder to the
     *  file manager, in its own task, opened at it. */
    private fun open(path: String, result: MethodChannel.Result) {
        val file = File(path)
        if (file.isDirectory) {
            startActivity(
                Intent(this, MainActivity::class.java)
                    .putExtra(FOLDER, path)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            )
            result.success(null)
            return
        }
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

    /** Every app with an activity to start, the file manager among them: its
     *  name, what starts it, and its icon as a PNG, the one-colour layer
     *  where it has one, and then the icon in colour too, small, for the
     *  colour of its tile. */
    private fun apps(): List<Map<String, Any?>> {
        val launcher = getSystemService(LauncherApps::class.java)
        val metrics = resources.displayMetrics
        val side = (ICON_DP * metrics.density).toInt()
        return launcher.getActivityList(null, Process.myUserHandle())
            .map { info ->
                val icon = info.getIcon(metrics.densityDpi)
                val monochrome = if (Build.VERSION.SDK_INT >= 33 && icon is AdaptiveIconDrawable) icon.monochrome else null
                mapOf(
                    "id" to info.componentName.flattenToString(),
                    "label" to info.label.toString(),
                    "icon" to png(monochrome ?: icon, side, layer = monochrome != null),
                    "themed" to (monochrome != null),
                    "colour" to monochrome?.let { png(icon, side / 2, layer = false) },
                )
            }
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

    /** Starts the app [id] names; false where it is not installed, as a
     *  pinned app's file outlives the app. */
    private fun launch(id: String): Boolean {
        val component = ComponentName.unflattenFromString(id) ?: return false
        return try {
            getSystemService(LauncherApps::class.java).startMainActivity(component, Process.myUserHandle(), null, null)
            true
        } catch (e: Exception) {
            false
        }
    }

    private companion object {
        const val storageRequest = 1

        /** An icon's side: the largest a tile draws one, 40px, and some over. */
        const val ICON_DP = 48

        /** The extra naming the folder the file manager opens at. */
        const val FOLDER = "org.klaku.files.FOLDER"
    }
}
