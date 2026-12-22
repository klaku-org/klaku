package org.klaku.connect

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Starts the service once the phone has started, so paired devices reach
 *  it without the app being opened first. */
class StartAtBoot : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) ConnectService.start(context)
    }
}
