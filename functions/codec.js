'use strict';

// Wire format shared with Dart (lib/bridge/sms_codec.dart) and Kotlin (SmsCodec.kt):
//   #APPMSG#<id>|<ts36>|<text>
const TAG = '#APPMSG#';
const RE = /^#APPMSG#([a-z0-9]{6,12})\|([a-z0-9]{1,10})\|([\s\S]*)$/;

function encode({ id, tsMs, text }) {
  return `${TAG}${id}|${Math.floor(tsMs / 1000).toString(36)}|${text}`;
}

/** @returns {{id:string, tsMs:number, text:string} | null} */
function decode(body) {
  const m = RE.exec(String(body || '').replace(/^\s+/, ''));
  if (!m) return null;
  const secs = parseInt(m[2], 36);
  if (!Number.isFinite(secs)) return null;
  return { id: m[1], tsMs: secs * 1000, text: m[3] };
}

/** Same rules as lib/core/phone.dart (default country +95). */
function normalizePhone(raw, defaultCc = '+95') {
  let s = String(raw || '').trim().replace(/[\s\-().]/g, '');
  if (!s) return s;
  if (s.startsWith('00')) s = '+' + s.slice(2);
  else if (s.startsWith('0')) s = defaultCc + s.slice(1);
  else if (!s.startsWith('+')) s = '+' + s;
  return s;
}

module.exports = { TAG, encode, decode, normalizePhone };
