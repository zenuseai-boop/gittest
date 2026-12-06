import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'bridge/sms_bridge.dart';
import 'core/constants.dart';
import 'services/app_services.dart';
import 'services/app_settings.dart';
import 'services/chat_repository.dart';
import 'services/connectivity_service.dart';
import 'services/demo_chat_repository.dart';
import 'services/firebase_chat_repository.dart';
import 'services/local_message_store.dart';
import 'services/messaging_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));

  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs);
  final local = await LocalMessageStore.load(prefs);

  var firebaseOk = false;
  if (!kForceDemo) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      firebaseOk = true;
    } catch (e) {
      debugPrint('Firebase not configured -> demo mode ($e)');
    }
  }
  final ChatRepository repo =
      firebaseOk ? FirebaseChatRepository() : DemoChatRepository();

  final conn = ConnectivityService();
  final services = AppServices(
    settings: settings,
    local: local,
    repo: repo,
    conn: conn,
    sms: SmsBridge(),
    messaging: MessagingService(),
  );

  await conn.start();
  await services.start();
  if (firebaseOk && settings.setupDone && repo.ready) {
    // already registered: refresh the FCM token in the background
    services.messaging.start(repo);
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<AppServices>.value(value: services),
        ChangeNotifierProvider<AppSettings>.value(value: settings),
        ChangeNotifierProvider<ConnectivityService>.value(value: conn),
        ChangeNotifierProvider<LocalMessageStore>.value(value: local),
      ],
      child: const MochiChatApp(),
    ),
  );
}
