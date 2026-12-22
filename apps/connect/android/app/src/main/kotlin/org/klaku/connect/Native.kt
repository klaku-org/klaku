package org.klaku.connect

import android.content.Context
import android.content.pm.PackageManager
import android.os.Process

/** The service itself, in Rust (connectd/android), and what it asks of
 *  Kotlin. */
object Native {
    init {
        System.loadLibrary("klaku_connectd_android")
    }

    /** Starts the service with its state in [state], naming the device
     *  [name] unless one was chosen before. Answers null once it listens,
     *  or why it could not start. */
    @JvmStatic
    external fun start(context: Context, state: String, name: String): String?

    @JvmStatic
    external fun stop()

    private lateinit var packages: PackageManager

    /** Whether the app running as [uid] is signed with the same key as this
     *  one: one of Klaku's, and so allowed to use the service. Asked by the
     *  service for each app that connects to its socket. */
    @JvmStatic
    fun isKlakuApp(uid: Int): Boolean =
        packages.checkSignatures(Process.myUid(), uid) == PackageManager.SIGNATURE_MATCH

    /** Must be called before [start]. */
    fun use(context: Context) {
        packages = context.packageManager
    }
}
