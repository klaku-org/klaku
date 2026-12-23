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
import java.io.ByteArrayOutputStream
import java.io.File
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** The file manager, and the little of Android it needs that Dart cannot
 *  reach: where its folders are, the user's leave to use shared storage,
 *  handing a file to the app made for it (a folder's being this one), and
 *  the folder it was opened at; and, for [HomeActivity], the
 *  apps there are to start and their icons, starting one, word when they
 *  change, and the Home button pressed while home. */
open class MainActivity : FlutterActivity(), StorageApi, AppsApi {
    /** The answer awaited from the permission dialog, before Android 11. */
    private var asking: CompletableDeferred<Unit>? = null

    /** To tell Dart of a Home press, or a folder to open. */
    private var activity: ActivityApi? = null

    /** Where calls into Dart run, cancelled with the activity. */
    protected val scope = MainScope()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        StorageApi.setUp(messenger, this)
        AppsApi.setUp(messenger, this)
        activity = ActivityApi(messenger)
    }

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    override fun dirs(): StorageDirs {
        // Deprecated for scoped storage; with all-files access it is the
        // folder the user calls storage.
        @Suppress("DEPRECATION")
        val shared = Environment.getExternalStorageDirectory().path
        return StorageDirs(app = filesDir.path, shared = shared)
    }

    override fun hasAllFilesAccess() = hasAccess()

    override fun folder(): String? = intent?.getStringExtra(FOLDER)

    /** Icons are drawn off the main thread: there may be a hundred apps. */
    override suspend fun apps() = withContext(Dispatchers.Default) { installedApps() }

    /** Calls into Dart. One Dart is not listening for is dropped. */
    private fun tell(call: suspend (ActivityApi) -> Unit) {
        val api = activity ?: return
        scope.launch { runCatching { call(api) } }
    }

    /** Home pressed with home already showing comes as a new intent; Dart
     *  goes back to the desktop. A folder opened with the file manager
     *  running comes as one too; Dart opens it in place of what was. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) tell { it.homePressed() }
        intent.getStringExtra(FOLDER)?.let { path -> tell { it.openFolder(path) } }
    }

    /** Hands the file at [path] to the app made for it, through
     *  [OpenProvider], which lets that app read it alone; a folder to the
     *  file manager, in its own task, opened at it. */
    override fun open(path: String) {
        val file = File(path)
        if (file.isDirectory) {
            startActivity(
                Intent(this, MainActivity::class.java)
                    .putExtra(FOLDER, path)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            )
            return
        }
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(OpenProvider.uriFor(file), OpenProvider.typeOf(file))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (e: ActivityNotFoundException) {
            throw FlutterError("none", "No app opens ${file.name}", null)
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
    override suspend fun askAllFilesAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:$packageName"))
            )
            return
        }
        asking?.complete(Unit)
        val answer = CompletableDeferred<Unit>()
        asking = answer
        requestPermissions(
            arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE, Manifest.permission.READ_EXTERNAL_STORAGE),
            storageRequest,
        )
        answer.await()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != storageRequest) return
        asking?.complete(Unit)
        asking = null
    }

    /** Each time an app is installed, removed or updated, while Dart
     *  listens. */
    override fun appsChanges(): Flow<Boolean> = callbackFlow {
        val callback = object : LauncherApps.Callback() {
            override fun onPackageAdded(packageName: String, user: UserHandle) { trySend(true) }
            override fun onPackageRemoved(packageName: String, user: UserHandle) { trySend(true) }
            override fun onPackageChanged(packageName: String, user: UserHandle) { trySend(true) }
            override fun onPackagesAvailable(packageNames: Array<out String>, user: UserHandle, replacing: Boolean) { trySend(true) }
            override fun onPackagesUnavailable(packageNames: Array<out String>, user: UserHandle, replacing: Boolean) { trySend(true) }
        }
        val launcher = getSystemService(LauncherApps::class.java)
        launcher.registerCallback(callback, Handler(Looper.getMainLooper()))
        awaitClose { launcher.unregisterCallback(callback) }
    }

    /** Every app with an activity to start, the file manager among them: its
     *  name, what starts it, and its icon as a PNG, the one-colour layer
     *  where it has one, and then the icon in colour too, small, for the
     *  colour of its tile. */
    private fun installedApps(): List<AndroidApp> {
        val launcher = getSystemService(LauncherApps::class.java)
        val metrics = resources.displayMetrics
        val side = (ICON_DP * metrics.density).toInt()
        return launcher.getActivityList(null, Process.myUserHandle())
            .map { info ->
                val icon = info.getIcon(metrics.densityDpi)
                val monochrome = if (Build.VERSION.SDK_INT >= 33 && icon is AdaptiveIconDrawable) icon.monochrome else null
                AndroidApp(
                    id = info.componentName.flattenToString(),
                    label = info.label.toString(),
                    icon = png(monochrome ?: icon, side, layer = monochrome != null),
                    themed = monochrome != null,
                    colour = monochrome?.let { png(icon, side / 2, layer = false) },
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
    override fun launch(id: String): Boolean {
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
