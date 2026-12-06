package com.mochichat.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import org.json.JSONArray
import org.json.JSONObject

/**
 * Catches `#APPMSG#...` SMS (sent by the gateway) even when the app is closed,
 * parks them in a native inbox and notifies the user. The Flutter side drains
 * the inbox into the chat (see SmsBridge.peekInbox / ackInbox).
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        if (parts.isEmpty()) return
        val body = parts.joinToString("") { it.messageBody ?: "" }
        val parsed = SmsCodec.parse(body) ?: return

        val prefs = context.getSharedPreferences(SmsBridge.PREFS, Context.MODE_PRIVATE)
        synchronized(SmsBridge.lock) {
            val arr = JSONArray(prefs.getString("inbox", "[]"))
            for (i in 0 until arr.length()) {
                if (arr.getJSONObject(i).optString("id") == parsed.id) return // duplicate
            }
            arr.put(
                JSONObject()
                    .put("id", parsed.id)
                    .put("ts", parsed.tsSeconds)
                    .put("text", parsed.text)
            )
            prefs.edit().putString("inbox", arr.toString()).apply()
        }

        SmsBridge.sink?.success("incoming")
        if (!SmsBridge.inForeground) {
            val name = prefs.getString("partnerName", null) ?: "Mochi Chat"
            Notifier.showMessage(context, name, parsed.text, parsed.id.hashCode())
        }
    }
}
