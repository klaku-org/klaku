package org.klaku.files

import android.app.WallpaperManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import java.io.ByteArrayOutputStream
import kotlin.math.max
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.withContext

/** The phone's home screen: the same app as [MainActivity], over its own
 *  engine, in a task of its own, from Dart's `homeMain`. The file manager is
 *  an app on it like any other, which opens in its own task. Home draws the
 *  wallpaper itself, read here, as the system's settings chose it. */
class HomeActivity : MainActivity(), WallpaperApi {
    override fun getDartEntrypointFunctionName(): String = "homeMain"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WallpaperApi.setUp(flutterEngine.dartExecutor.binaryMessenger, this)
    }

    /** The wallpaper is read and drawn off the main thread. */
    override suspend fun read() = withContext(Dispatchers.Default) { wallpaper() }

    /** The wallpaper as a JPEG, as large as covers the screen and no larger;
     *  none where Android will not give it, as without storage access. */
    private fun wallpaper(): ByteArray? {
        val drawable = try {
            WallpaperManager.getInstance(this).drawable
        } catch (e: SecurityException) {
            null
        } ?: return null
        val metrics = resources.displayMetrics
        val width = drawable.intrinsicWidth.takeIf { it > 0 } ?: metrics.widthPixels
        val height = drawable.intrinsicHeight.takeIf { it > 0 } ?: metrics.heightPixels
        val scale = minOf(1f, max(metrics.widthPixels.toFloat() / width, metrics.heightPixels.toFloat() / height))
        val w = (width * scale).roundToInt()
        val h = (height * scale).roundToInt()
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, w, h, true)
        } else {
            Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also {
                drawable.setBounds(0, 0, w, h)
                drawable.draw(Canvas(it))
            }
        }
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.JPEG, 90, it) }.toByteArray()
    }

    /** Each time the wallpaper changes, while Dart listens: heard as its
     *  colours change, from Android 8.1. */
    override fun wallpaperChanges(): Flow<Boolean> = callbackFlow {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) {
            awaitClose {}
            return@callbackFlow
        }
        val changed = WallpaperManager.OnColorsChangedListener { _, _ -> trySend(true) }
        val manager = WallpaperManager.getInstance(this@HomeActivity)
        manager.addOnColorsChangedListener(changed, Handler(Looper.getMainLooper()))
        awaitClose { manager.removeOnColorsChangedListener(changed) }
    }
}
