package org.klaku.keyboard

import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** The app as opened from the launcher: setting the keyboard up, which
 *  only the system's own screens can do, and a field to try it in. */
class MainActivity : FlutterActivity(), SetupHostApi {
    private var setup: SetupFlutterApi? = null

    /** Where calls into Dart run, cancelled with the activity. */
    private val scope = MainScope()

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        moveOldFiles(this)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SetupHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, this)
        setup = SetupFlutterApi(flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun turnOn() = startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))

    override fun choose() = getSystemService(InputMethodManager::class.java).showInputMethodPicker()

    /** Back from the system's settings, or its list of keyboards closed. */
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) setup?.let { api -> scope.launch { runCatching { api.changed() } } }
    }

    override fun step(): String {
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
