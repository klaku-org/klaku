package org.klaku.keyboard

import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The app as opened from the launcher: setting the keyboard up, which
 *  only the system's own screens can do, and a field to try it in. */
class MainActivity : FlutterActivity() {
    private var setup: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Where the keyboard keeps the words it learns: the same folder as
        // KeyboardService's.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.keyboard/dir").setMethodCallHandler { _, result -> result.success(filesDir.path) }
        setup = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.klaku.keyboard/setup").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "step" -> result.success(step())
                    "turnOn" -> {
                        startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                        result.success(null)
                    }
                    "choose" -> {
                        getSystemService(InputMethodManager::class.java).showInputMethodPicker()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    /** Back from the system's settings, or its list of keyboards closed. */
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) setup?.invokeMethod("changed", null)
    }

    private fun step(): String {
        val id = ComponentName(this, KeyboardService::class.java).flattenToShortString()
        val enabled = getSystemService(InputMethodManager::class.java).enabledInputMethodList.any { it.id == id }
        val chosen = Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD) == id
        return when {
            chosen -> "chosen"
            enabled -> "on"
            else -> "off"
        }
    }
}
