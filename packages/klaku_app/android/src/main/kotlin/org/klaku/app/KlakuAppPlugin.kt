package org.klaku.app

import android.content.Context
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** For klaku_app's `KlakuPlatform`: the app's folders, and the system's
 *  accent from Android 12's palette, through the API in `KlakuHost.g.kt`. */
class KlakuAppPlugin : FlutterPlugin, KlakuHostApi {
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        KlakuHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        KlakuHostApi.setUp(binding.binaryMessenger, null)
    }

    override fun folders() = HostFolders(files = context.filesDir.path, cache = context.cacheDir.path)

    override fun accent(): Long? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) context.getColor(android.R.color.system_accent1_500).toLong() else null
}
