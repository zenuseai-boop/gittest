'use strict';

const { onRequest } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { defineSecret, defineString } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');
const { encode, decode, normalizePhone } = require('./codec');

admin.initializeApp();
const db = admin.firestore();
const { FieldValue, Timestamp } = admin.firestore;

const TWILIO_ACCOUNT_SID = defineSecret('TWILIO_ACCOUNT_SID');
const TWILIO_AUTH_TOKEN = defineSecret('TWILIO_AUTH_TOKEN');
const TWILIO_FROM = defineString('TWILIO_FROM', { description: 'Twilio number that sends/receives the bridge SMS, e.g. +1415...' });
// Optional: shared secret for the "relay phone" mode (an always-online Android
// phone that forwards SMS with an app like SMS Forwarder -> POST JSON).
const RELAY_SECRET = defineString('RELAY_SECRET', { default: '' });
// How long to wait for an app-level delivery ack before falling back to SMS.
const FALLBACK_DELAY_MS = 45 * 1000;

function twilio() {
  return require('twilio')(TWILIO_ACCOUNT_SID.value(), TWILIO_AUTH_TOKEN.value());
}

async function userByPhone(phone) {
  if (!phone) return null;
  const q = await db.collection('users').where('phone', '==', phone).limit(1).get();
  if (q.empty) return null;
  const d = q.docs[0];
  return { uid: d.id, ...d.data() };
}

// ---------------------------------------------------------------------------
// 1) SMS -> Internet:  Twilio webhook (or relay phone) -> Firestore -> push
// ---------------------------------------------------------------------------
exports.smsInbound = onRequest(
  { secrets: [TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN], cors: false },
  async (req, res) => {
    if (req.method !== 'POST') return res.status(405).send('POST only');

    const b = req.body || {};
    let from;
    let body;
    if (b.From !== undefined) {
      // Twilio: verify the signature (set PUBLIC_WEBHOOK_URL to the exact URL configured in Twilio)
      const url = process.env.PUBLIC_WEBHOOK_URL;
      if (url) {
        const ok = require('twilio').validateRequest(
          TWILIO_AUTH_TOKEN.value(), req.get('X-Twilio-Signature') || '', url, b);
        if (!ok) return res.status(403).send('bad signature');
      }
      from = normalizePhone(b.From);
      body = String(b.Body || '');
    } else {
      // Relay phone mode
      const secret = RELAY_SECRET.value();
      if (!secret || req.get('x-relay-secret') !== secret) return res.status(403).send('forbidden');
      from = normalizePhone(b.from || b.sender || '');
      body = String(b.body || b.message || b.text || '');
    }

    const payload = decode(body);
    const twiml = '<?xml version="1.0" encoding="UTF-8"?><Response></Response>';
    const done = () => res.status(200).type('text/xml').send(twiml);
    if (!payload) return done(); // not a bridge message

    const sender = await userByPhone(from);
    if (!sender || !sender.partnerPhone) {
      logger.warn('bridge SMS from unknown number', { from });
      return done();
    }
    const receiver = await userByPhone(normalizePhone(sender.partnerPhone));
    if (!receiver) {
      logger.warn('partner not registered', { from });
      return done();
    }

    const chatId = [sender.uid, receiver.uid].sort().join('_');
    const chatRef = db.collection('chats').doc(chatId);
    const msgRef = chatRef.collection('messages').doc(payload.id);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(msgRef);
      if (snap.exists) return; // the phone already synced it itself
      tx.set(chatRef, {
        members: [sender.uid, receiver.uid].sort(),
        lastText: payload.text,
        lastAt: payload.tsMs,
        lastSender: sender.uid,
        unread: { [receiver.uid]: FieldValue.increment(1) },
      }, { merge: true });
      tx.set(msgRef, {
        senderId: sender.uid,
        receiverId: receiver.uid,
        text: payload.text,
        clientTs: payload.tsMs,
        via: 'sms',
        createdAt: FieldValue.serverTimestamp(),
      });
    });
    return done();
  });

// ---------------------------------------------------------------------------
// 2) Every new message: push to the receiver; arm the SMS fallback for Android
// ---------------------------------------------------------------------------
exports.onMessageCreated = onDocumentCreated('chats/{chatId}/messages/{messageId}', async (event) => {
  const snap = event.data;
  if (!snap) return;
  const m = snap.data();
  const [senderDoc, receiverDoc] = await Promise.all([
    db.collection('users').doc(m.senderId).get(),
    db.collection('users').doc(m.receiverId).get(),
  ]);
  if (!receiverDoc.exists) return;
  const receiver = receiverDoc.data();
  const senderName = (senderDoc.exists && senderDoc.data().name) || 'New message';

  if (receiver.fcmToken) {
    try {
      await admin.messaging().send({
        token: receiver.fcmToken,
        notification: { title: senderName, body: m.text },
        data: { type: 'chat', chatId: event.params.chatId, messageId: event.params.messageId },
        android: { priority: 'high', notification: { channelId: 'chat_messages' } },
        apns: { payload: { aps: { sound: 'default' } } },
      });
    } catch (e) {
      logger.warn('FCM failed', { code: e.code });
      if (e.code === 'messaging/registration-token-not-registered') {
        await receiverDoc.ref.update({ fcmToken: FieldValue.delete() });
      }
    }
  }

  // Internet -> offline Android: if the phone does not acknowledge within
  // FALLBACK_DELAY_MS, the sweep below sends the message as SMS.
  if (receiver.platform === 'android' && receiver.phone) {
    await snap.ref.update({
      smsFallback: 'pending',
      smsFallbackDue: Timestamp.fromMillis(Date.now() + FALLBACK_DELAY_MS),
    });
  }
});

// ---------------------------------------------------------------------------
// 3) Internet -> SMS:  sweep un-acknowledged messages and text them to Android
// ---------------------------------------------------------------------------
exports.smsFallbackSweep = onSchedule(
  { schedule: 'every 1 minutes', secrets: [TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN] },
  async () => {
    const q = await db.collectionGroup('messages').where('smsFallback', '==', 'pending').limit(50).get();
    if (q.empty) return;
    const now = Date.now();
    for (const doc of q.docs) {
      const m = doc.data();
      if (m.deliveredAt || m.readAt) {
        await doc.ref.update({ smsFallback: 'cancelled' });
        continue;
      }
      if (!m.smsFallbackDue || m.smsFallbackDue.toMillis() > now) continue;
      const rec = await db.collection('users').doc(m.receiverId).get();
      const phone = rec.exists ? rec.data().phone : null;
      if (!phone) {
        await doc.ref.update({ smsFallback: 'no-phone' });
        continue;
      }
      try {
        await twilio().messages.create({
          from: TWILIO_FROM.value(),
          to: phone,
          body: encode({ id: doc.id, tsMs: Number(m.clientTs) || now, text: m.text }),
        });
        await doc.ref.update({ smsFallback: 'sent' });
      } catch (e) {
        logger.error('Twilio send failed', { err: e.message });
        await doc.ref.update({ smsFallback: 'error' });
      }
    }
  });
