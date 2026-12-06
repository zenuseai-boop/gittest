/// App-wide constants.
const String kAppName = 'Mochi Chat';

/// Prefix of every SMS that belongs to the bridge.
///
/// Wire format (identical in Dart, Kotlin and the Cloud Functions):
///   `#APPMSG#<id>|<ts36>|<text>`
///     id   = 6-12 chars [a-z0-9], the message id (idempotency key)
///     ts36 = unix seconds in base36 (original send time)
///     text = the message body (may contain any character, incl. `|`)
const String kMsgTag = '#APPMSG#';

/// Private two-person app. The SMS bridge routes to the single partner of an
/// account, so keep this at 1 unless you also extend the SMS payload with a
/// receiver code.
const int kMaxPartners = 1;

/// A partner is shown as "Online" when his last heartbeat is newer than this.
const Duration kPresenceStale = Duration(seconds: 90);

/// Default country calling code used when a number is typed in local format
/// (e.g. 09xxxxxxxxx -> +959xxxxxxxxx).
const String kDefaultCountryCode = '+95';

/// Title shown on the chat-list tab (the mock-up calls this screen "Contacts").
const String kChatsTitle = 'Contacts';

/// Force the offline UI preview with fake data (no Firebase needed):
///   flutter run --dart-define=DEMO=true
const bool kForceDemo = bool.fromEnvironment('DEMO');
