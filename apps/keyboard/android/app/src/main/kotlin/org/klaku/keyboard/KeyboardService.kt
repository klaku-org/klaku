package org.klaku.keyboard

import android.inputmethodservice.InputMethodService
import android.os.Build
import android.text.InputType
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

/** The keyboard: Android's input method, drawn by Flutter.
 *
 *  The engine is started once, with the service, and kept: Android keeps
 *  the service of the keyboard in use, so a field focused shows it at once.
 *  Dart is told of each field and each move of its cursor, and writes to it
 *  over the same channel. */
class KeyboardService : InputMethodService(), InputHostApi {
    private lateinit var engine: FlutterEngine
    private lateinit var input: InputFlutterApi

    /** Where calls into Dart run, cancelled with the service. */
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var view: FlutterView? = null

    /** How tall Dart draws the keyboard, in dp, which it says once drawn. */
    private var drawnHeight = DEFAULT_HEIGHT

    /** A field shown the keyboard, which Dart is told of once it listens. */
    private var started = false

    override fun onCreate() {
        super.onCreate()
        moveOldFiles(this)
        engine = FlutterEngine(this)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(FlutterInjector.instance().flutterLoader().findAppBundlePath(), "keyboardMain"),
        )
        InputHostApi.setUp(engine.dartExecutor.binaryMessenger, this)
        input = InputFlutterApi(engine.dartExecutor.binaryMessenger)
    }

    override fun ready() {
        if (started) start()
    }

    override fun backspace() = sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)

    override fun tap() {
        view?.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
    }

    override fun choose() = getSystemService(InputMethodManager::class.java).showInputMethodPicker()

    override fun height(height: Double) {
        drawnHeight = height
        view?.let { it.layoutParams = it.layoutParams.apply { this.height = px(drawnHeight) } }
    }

    override fun onCreateInputView(): View {
        view?.detachFromFlutterEngine()
        val flutter = FlutterView(this).also { it.attachToFlutterEngine(engine) }
        view = flutter
        return FrameLayout(this).apply { addView(flutter, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, px(drawnHeight))) }
    }

    /** Never the whole screen, as a keyboard turned sideways would be: there
     *  is no field of its own drawn to type into. */
    override fun onEvaluateFullscreenMode() = false

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        engine.lifecycleChannel.appIsResumed()
        started = true
        start()
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        super.onFinishInputView(finishingInput)
        started = false
        engine.lifecycleChannel.appIsPaused()
    }

    override fun onUpdateSelection(oldSelStart: Int, oldSelEnd: Int, newSelStart: Int, newSelEnd: Int, candidatesStart: Int, candidatesEnd: Int) {
        super.onUpdateSelection(oldSelStart, oldSelEnd, newSelStart, newSelEnd, candidatesStart, candidatesEnd)
        tell { input.cursor(before()) }
    }

    /** Calls into Dart. One Dart is not listening for is dropped: the
     *  field is told again once it says it is ready. */
    private fun tell(call: suspend () -> Unit) {
        scope.launch { runCatching { call() } }
    }

    override fun onDestroy() {
        scope.cancel()
        view?.detachFromFlutterEngine()
        engine.destroy()
        super.onDestroy()
    }

    private fun start() {
        val info = currentInputEditorInfo ?: return
        tell { input.start(field(info), before()) }
    }

    private fun before(): String = currentInputConnection?.getTextBeforeCursor(BEFORE, 0)?.toString() ?: ""

    /** A field that takes key presses alone, as a terminal does, rather than
     *  text. */
    private val raw get() = currentInputEditorInfo?.inputType == InputType.TYPE_NULL

    override fun write(text: String, replacing: Long) {
        val connection = currentInputConnection ?: return
        if (raw) {
            repeat(replacing.toInt()) { sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL) }
            text.forEach { sendKeyChar(it) }
            return
        }
        connection.beginBatchEdit()
        if (replacing > 0) connection.deleteSurroundingText(replacing.toInt(), 0)
        connection.commitText(text, 1)
        connection.endBatchEdit()
    }

    override fun enter() {
        val info = currentInputEditorInfo ?: return
        val action = info.imeOptions and EditorInfo.IME_MASK_ACTION
        if (info.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION == 0 && action in ACTIONS) {
            currentInputConnection?.performEditorAction(action)
        } else {
            sendKeyChar('\n')
        }
    }

    /** The field, as Dart's `Field` has it. */
    private fun field(info: EditorInfo): FieldInfo {
        val type = info.inputType
        val kind = when (type and InputType.TYPE_MASK_CLASS) {
            InputType.TYPE_CLASS_NUMBER, InputType.TYPE_CLASS_DATETIME -> "number"
            InputType.TYPE_CLASS_PHONE -> "phone"
            InputType.TYPE_CLASS_TEXT -> when (type and InputType.TYPE_MASK_VARIATION) {
                InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS, InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS -> "email"
                InputType.TYPE_TEXT_VARIATION_URI -> "url"
                InputType.TYPE_TEXT_VARIATION_PASSWORD, InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
                InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD, InputType.TYPE_NUMBER_VARIATION_PASSWORD -> "password"
                else -> "text"
            }
            else -> "text"
        }
        val text = type and InputType.TYPE_MASK_CLASS == InputType.TYPE_CLASS_TEXT
        val caps = when {
            !text -> "none"
            type and InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS != 0 -> "characters"
            type and InputType.TYPE_TEXT_FLAG_CAP_WORDS != 0 -> "words"
            type and InputType.TYPE_TEXT_FLAG_CAP_SENTENCES != 0 -> "sentences"
            else -> "none"
        }
        val multiLine = text && type and InputType.TYPE_TEXT_FLAG_MULTI_LINE != 0
        val action = info.imeOptions and EditorInfo.IME_MASK_ACTION
        val enter = when {
            info.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION == 0 && action in ACTIONS -> ACTIONS.getValue(action)
            multiLine -> "newline"
            else -> "enter"
        }
        val suggests = kind == "text" && !raw && type and InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS == 0
        return FieldInfo(kind = kind, caps = caps, enter = enter, suggests = suggests)
    }

    /** The newest emoji the system font draws, by the version of Android
     *  that brought it. */
    override fun emojiVersion(): Double = when {
        Build.VERSION.SDK_INT >= 36 -> 16.0
        Build.VERSION.SDK_INT >= 35 -> 15.1
        Build.VERSION.SDK_INT >= 34 -> 15.0
        Build.VERSION.SDK_INT >= 33 -> 14.0
        Build.VERSION.SDK_INT >= 31 -> 13.1
        Build.VERSION.SDK_INT >= 30 -> 13.0
        Build.VERSION.SDK_INT >= 29 -> 12.0
        Build.VERSION.SDK_INT >= 28 -> 11.0
        Build.VERSION.SDK_INT >= 26 -> 5.0
        else -> 4.0
    }

    private fun px(dp: Double) = (dp * resources.displayMetrics.density).roundToInt()

    private companion object {
        /** Dart's `KeyboardView.heightOf(4)`, till it says. */
        const val DEFAULT_HEIGHT = 272.0

        /** How much of the text before the cursor Dart is told: enough for
         *  the word being typed and the sentence's end before it. */
        const val BEFORE = 64

        /** What enter does, where a field asks for more than a new line. */
        val ACTIONS = mapOf(
            EditorInfo.IME_ACTION_GO to "go",
            EditorInfo.IME_ACTION_SEARCH to "search",
            EditorInfo.IME_ACTION_SEND to "send",
            EditorInfo.IME_ACTION_NEXT to "next",
            EditorInfo.IME_ACTION_PREVIOUS to "previous",
            EditorInfo.IME_ACTION_DONE to "done",
        )
    }
}
