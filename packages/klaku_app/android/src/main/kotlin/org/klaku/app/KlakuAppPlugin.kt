package org.klaku.app

import android.content.Context
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** For klaku_app's KlakuApp: the system's accent, Android 12's palette; and
 *  where Klaku's own settings are kept. */
class KlakuAppPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "org.klaku.app/appearance")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // The palette's accent at its middle tone, as an ARGB int; null
            // before Android 12, which has none.
            "accent" -> result.success(
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) context.getColor(android.R.color.system_accent1_500) else null,
            )
            // Where Klaku's settings are kept: the app's own files.
            "configDir" -> result.success("${context.filesDir.path}/config")
            else -> result.notImplemented()
        }
    }
}
