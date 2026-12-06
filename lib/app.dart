import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/intro_screen.dart';
import 'screens/setup_screen.dart';
import 'services/app_services.dart';
import 'services/app_settings.dart';

class MochiChatApp extends StatelessWidget {
  const MochiChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Root(),
    );
  }
}

/// Intro (first launch only) -> Setup (first launch) -> Home.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final demo = context.read<AppServices>().repo.isDemo;

    if (!settings.introSeen && !demo) {
      return IntroScreen(onStart: () => settings.update(introSeen: true));
    }
    if (!settings.setupDone && !demo) {
      return SetupScreen(onDone: () => setState(() {}));
    }
    if (demo && !settings.introSeen) {
      return IntroScreen(onStart: () => settings.update(introSeen: true));
    }
    return const HomeShell();
  }
}
