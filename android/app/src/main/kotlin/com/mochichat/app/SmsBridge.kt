package com.mochichat.app

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

/** Platform channel `mochichat/sms` + event channel `mochichat/sms_events`. */
class SmsBridge(private val ctx: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    companion object {
        const val PREFS = "mochichat_sms"
        val lock = Any()

        @Volatile var sink: EventChannel.EventSink? = null
        @Volatile var inForeground = false
    }

    init {
        MethodChannel(messenger, "mochichat/sms").setMethodCallHandler(this)
        EventChannel(messenger, "mochichat/sms_events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(args: Any?, events: EventChannel.EventSink?) { sink = events }
            override fun onCancel(args: Any?) { sink = null }
        })
    }

    private val prefs get() = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "sendSms" -> sendSms(call.argument<String>("to"), call.argument<String>("body"), result)
            "peekInbox" -> {
                val out = ArrayList<Map<String, Any>>()
                synchronized(lock) {
                    val arr = JSONArray(prefs.getString("inbox", "[]"))
                    for (i in 0 until arr.length()) {
                        val o = arr.getJSONObject(i)
                        out.add(mapOf("id" to o.getString("id"), "ts" to o.getLong("ts"), "text" to o.getString("text")))
                    }
                }
                result.success(out)
            }
            "ackInbox" -> {
                val ids = (call.argument<List<String>>("ids") ?: emptyList()).toSet()
                synchronized(lock) {
                    val arr = JSONArray(prefs.getString("inbox", "[]"))
                    val keep = JSONArray()
                    for (i in 0 until arr.length()) {
                        val o = arr.getJSONObject(i)
                        if (o.getString("id") !in ids) keep.put(o)
                    }
                    prefs.edit().putString("inbox", keep.toString()).apply()
                }
                result.success(null)
            }
            "setPartnerName" -> {
                prefs.edit().putString("partnerName", call.argument<String>("name")).apply()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun sendSms(to: String?, body: String?, result: MethodChannel.Result) {
        if (to.isNullOrBlank() || body == null) {
            result.error("bad_args", "to/body required", null); return
        }
        val replied = AtomicBoolean(false)
        fun reply(ok: Boolean) { if (replied.compareAndSet(false, true)) result.success(ok) }
        try {
            val sms: SmsManager =
                if (Build.VERSION.SDK_INT >= 31) ctx.getSystemService(SmsManager::class.java)
                else @Suppress("DEPRECATION") SmsManager.getDefault()
            val parts = sms.divideMessage(body)
            val action = "com.mochichat.app.SMS_SENT_" + System.nanoTime()
            val remaining = AtomicInteger(parts.size)
            val failed = AtomicBoolean(false)
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(c: Context, i: Intent) {
                    if (resultCode != Activity.RESULT_OK) failed.set(true)
                    if (remaining.decrementAndGet() == 0) {
                        try { ctx.unregisterReceiver(this) } catch (_: Exception) {}
                        reply(!failed.get())
                    }
                }
            }
            ContextCompat.registerReceiver(
                ctx, receiver, IntentFilter(action), ContextCompat.RECEIVER_NOT_EXPORTED
            )
            val pi = PendingIntent.getBroadcast(
                ctx, 0, Intent(action).setPackage(ctx.packageName), PendingIntent.FLAG_IMMUTABLE
            )
            val sentIntents = ArrayList<PendingIntent>().apply { repeat(parts.size) { add(pi) } }
            sms.sendMultipartTextMessage(to, null, parts, sentIntents, null)
            Handler(Looper.getMainLooper()).postDelayed({
                try { ctx.unregisterReceiver(receiver) } catch (_: Exception) {}
                reply(false)
            }, 30_000)
        } catch (e: Exception) {
            reply(false)
        }
    }
}
