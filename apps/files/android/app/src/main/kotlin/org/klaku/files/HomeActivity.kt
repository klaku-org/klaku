package org.klaku.files

/** The phone's home screen: the same app as [MainActivity], over its own
 *  engine, in a task of its own, from Dart's `homeMain`. The file manager is
 *  an app on it like any other, which opens in its own task. */
class HomeActivity : MainActivity() {
    override fun getDartEntrypointFunctionName(): String = "homeMain"
}
