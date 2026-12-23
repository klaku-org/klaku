package org.klaku.keyboard

import android.content.Context
import android.util.Log
import java.io.File

/** Moves the keyboard's files from `filesDir`, where it kept them until the
 *  platform's folders came in, into `config/klaku/keyboard`, where it keeps
 *  them now.
 *
 *  It runs on the main thread before either engine runs Dart: the app and
 *  the keyboard are two engines in one process, and the keyboard replaces
 *  its words file whole on each save, so a move made from Dart in one engine
 *  could be overwritten by the other. A file moves only when there is none
 *  at its new place. Delete this after the release that brings it. */
internal fun moveOldFiles(context: Context) {
    val folder = File(context.filesDir, "config/klaku/keyboard")
    for (name in listOf("words.json", "settings.json")) {
        val old = File(context.filesDir, name)
        if (!old.exists()) continue
        val new = File(folder, name)
        if (new.exists()) {
            Log.w("KlakuKeyboard", "$name is in both folders; keeping ${new.path}")
            continue
        }
        folder.mkdirs()
        if (!old.renameTo(new)) Log.w("KlakuKeyboard", "could not move ${old.path} to ${new.path}")
    }
}
