'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { encode, decode, normalizePhone } = require('../codec');

test('round trip incl. pipes, newlines and Burmese', () => {
  const text = 'မင်္ဂလာပါ | hello\nline2';
  const body = encode({ id: 'ab12cd34', tsMs: 1765000000000, text });
  assert.ok(body.startsWith('#APPMSG#ab12cd34|'));
  const d = decode(body);
  assert.strictEqual(d.id, 'ab12cd34');
  assert.strictEqual(d.text, text);
  assert.strictEqual(d.tsMs, 1765000000000);
});

test('ignores normal SMS', () => {
  assert.strictEqual(decode('Your code is 1234'), null);
  assert.strictEqual(decode('#APPMSG#bad'), null);
});

test('phone normalisation', () => {
  assert.strictEqual(normalizePhone('09 123-456 789'), '+959123456789');
  assert.strictEqual(normalizePhone('00959123456789'), '+959123456789');
  assert.strictEqual(normalizePhone('+1 (415) 555-0100'), '+14155550100');
});
