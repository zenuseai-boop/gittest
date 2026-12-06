# Mochi Chat 💜

နှစ်ယောက်သီးသန့် **Cross-platform Hybrid Chat App** (Flutter · Android + iOS)

* **Online mode** – Firebase Auth + Firestore real-time 1-on-1 chat, FCM/APNs push
* **SMS-to-Internet bridge** – Android မှာ Internet ပြတ်ရင် `#APPMSG#` tag ပါတဲ့ SMS ကို Gateway (Twilio / relay phone) ဆီပို့ → Server က Firestore ထဲထည့် → iOS ကို push
  ပြောင်းပြန် iOS → offline Android ကိုလည်း Server က SMS ပြန်ပို့ပေးတယ်
* **iOS offline fallback** – Messages composer ကို စာ+tag ဖြည့်ပြီး ဖွင့်ပေး (Send တစ်ချက်နှိပ်)
* **Smart switching** – Internet အမှန်တကယ်ရောက်/မရောက် (DNS+TCP check) ကိုကြည့်ပြီး Auto SMS mode ပြောင်း၊ Settings မှာ Auto / Always SMS / Always Internet ရွေးလို့ရ
* UI = design mock-up 5 ပုံအတိုင်း (Intro, Chats, Chat, Mochi keyboard, Shared Media) + `Background.zip` wallpaper များ

```
Android (offline) ──SMS "#APPMSG#id|ts|text"──▶ Twilio ──webhook──▶ Cloud Function ─▶ Firestore ─▶ FCM ─▶ iOS
iOS (online)  ─▶ Firestore ─▶ Cloud Function ─(Android မ ack ရင် ၄၅ စက္ကန့်နောက်)─SMS─▶ Android SmsReceiver ─▶ Chat
iOS (offline) ──Messages composer (Send နှိပ်)──▶ Twilio ─▶ …(အပေါ်နဲ့တူ)
```

## 1. Preview (Firebase မလိုဘဲ UI ကြည့်ရန်)

```bash
flutter pub get
flutter run                      # Firebase မရှိရင် demo data နဲ့ အလိုအလျောက် preview mode
flutter run --dart-define=DEMO=true   # Firebase ရှိနေလည်း demo ကို အတင်းပြ
```

## 2. Firebase setup

1. Firebase console မှာ project ဆောက် → **Authentication → Anonymous** ဖွင့်၊ **Firestore** ဖန်တီး
2. Android app ထည့် (package **`com.mochichat.app`**) → `google-services.json` ကို `android/app/` ထဲထည့် (git-ignored)
3. iOS app ထည့် (bundle `com.mochichat.mochiChat`) → `GoogleService-Info.plist` (အောက် iOS အပိုင်းကြည့်)
4. Rules/Indexes deploy:
   ```bash
   firebase deploy --only firestore
   ```

## 3. Cloud Functions + Twilio (SMS gateway)

```bash
cd functions && npm install
firebase functions:secrets:set TWILIO_ACCOUNT_SID
firebase functions:secrets:set TWILIO_AUTH_TOKEN
firebase deploy --only functions      # TWILIO_FROM (Twilio နံပါတ်) ကို prompt မေးမယ်
```

* Twilio number → **Messaging → "A message comes in"** webhook = `https://<region>-<project>.cloudfunctions.net/smsInbound` (HTTP POST)
* (ရွေးချယ်) signature စစ်ရန် function env `PUBLIC_WEBHOOK_URL` = အထက်က URL အတိအကျ
* **Relay phone mode** (Twilio မသုံးဘဲ internet ရှိတဲ့ Android ဖုန်းတစ်လုံးသုံးမယ်ဆို): `RELAY_SECRET` သတ်မှတ်ပြီး SMS Forwarder လို app ကနေ
  `POST /smsInbound` header `x-relay-secret: <secret>`, JSON `{"from":"+959…","body":"…"}` ပို့ပါ။ ပြောင်းပြန်ပို့ဖို့ `smsFallbackSweep` ထဲက Twilio ပို့တဲ့နေရာကို သင့် relay ဖုန်း API နဲ့ အစားထိုးပါ။
* App ရဲ့ **Settings → SMS gateway number** (သို့ first-run setup) မှာ Twilio/relay နံပါတ်ထည့်

Cost: Blaze plan လိုတယ် (scheduled function + outbound Twilio)။

## 4. Android (Git ready)

```bash
flutter pub get
flutter build apk --release          # APK: build/app/outputs/flutter-apk/app-release.apk
```

* `android/` ပြည့်စုံပြီး commit လုပ်လို့ရတယ် – `google-services.json` မရှိလည်း build ဖြစ်တယ် (preview mode)
* CI: `.github/workflows/android.yml` – repo secret `GOOGLE_SERVICES_JSON` (base64) ထည့်ရင် Firebase ပါတဲ့ APK ထုတ်ပေးတယ်
* Release signing: `android/key.properties` (git-ignored) ထည့်ရင် သုံးမယ်
* Native bridge: `android/app/src/main/kotlin/com/mochichat/app/`
  * `SmsBridge.kt` – `SmsManager` multipart ပို့ခြင်း + inbox + MethodChannel
  * `SmsReceiver.kt` – `SMS_RECEIVED` BroadcastReceiver (app ပိတ်ထားလည်း `#APPMSG#` ဖမ်း၊ notification ပြ)
* ပထမဆုံး setup ပြီးရင် **SMS + Notification permission** ခွင့်ပြုပါ

## 5. iOS

iOS Xcode project ကို git ထဲမထည့်ဘဲ Mac မှာ generate လုပ်တယ်:

```bash
tool/setup_ios.sh     # flutter create + AppDelegate/Info.plist/entitlements patch
```
ပြီးရင် Xcode မှာ `GoogleService-Info.plist` ထည့်၊ Push Notifications + Background Modes (Remote notifications) capability ဖွင့်၊ Firebase မှာ APNs key တင်ပါ။

## Message format (Dart · Kotlin · Functions သုံးခုလုံး တူ)

`#APPMSG#<id>|<ts36>|<text>` — `id` = message id (Firestore doc id၊ duplicate မဖြစ်စေဖို့), `ts36` = unix seconds base36, `text` = စာ (Burmese, `|`, newline ရတယ်)

Dedupe: Android မှာ SMS နဲ့ပို့ထားတဲ့စာကို internet ပြန်လာတဲ့အခါ Firestore ထဲ transaction နဲ့ တင် (gateway က အရင်ထည့်ပြီးသားဆို skip)။

## သိထားရမယ့်အချက်များ

* **Google Play** က SMS permission ကို တင်းကျပ်တယ် → sideload / GitHub release / private distribution သာသင့်
* SMS မှာ Burmese (Unicode) က ၁ segment = ၇၀ chars၊ header ~၂၂ chars ပါ
* Android က Gateway SMS ကို ကိုယ့် Messages inbox ထဲလည်း တွေ့ရမယ် (non-default SMS app မဖျက်နိုင်)
* Auth = Anonymous + ဖုန်းနံပါတ် pairing (OTP မစစ်) → app ပြန်ထည့်ရင် account အသစ်ဖြစ်မယ်။ လိုရင် Firebase Phone Auth ပြောင်းပါ
* Bridge က account တစ်ခုကို partner တစ်ယောက်ပဲ ယူဆထားတယ် (`kMaxPartners = 1`)
* Chat list tab title ကို design အတိုင်း "Contacts" လို့ထားတယ် – `lib/core/constants.dart` `kChatsTitle`
* Mochi keyboard က Latin only → ဗမာစာရိုက်ဖို့ keyboard ⚙ / Settings မှာ system keyboard ပြောင်းပါ
* Photo/File sharing, calls, music မပါသေး (UI button တွေပဲရှိ)

## Structure

```
lib/{core,models,bridge,services,controllers,widgets,screens}
android/            native Kotlin SMS bridge + Gradle (git ready)
functions/          smsInbound · onMessageCreated · smsFallbackSweep (+ codec tests)
firestore.rules  firestore.indexes.json  firebase.json
tool/setup_ios.sh   ios_overrides/
```
