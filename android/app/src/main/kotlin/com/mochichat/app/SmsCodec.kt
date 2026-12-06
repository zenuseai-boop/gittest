package com.mochichat.app

/** `#APPMSG#<id>|<ts36>|<text>` - same wire format as Dart and the Cloud Functions. */
object SmsCodec {
    private val re = Regex("^#APPMSG#([a-z0-9]{6,12})\\|([a-z0-9]{1,10})\\|([\\s\\S]*)$")

    data class Parsed(val id: String, val tsSeconds: Long, val text: String)

    fun parse(body: String): Parsed? {
        val m = re.find(body.trimStart()) ?: return null
        val ts = m.groupValues[2].toLongOrNull(36) ?: return null
        return Parsed(m.groupValues[1], ts, m.groupValues[3])
    }
}
