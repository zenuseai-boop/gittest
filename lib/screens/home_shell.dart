import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/home_controller.dart';
import '../services/app_services.dart';
import '../widgets/glass_nav_bar.dart';
import '../widgets/mochi_background.dart';
import 'conversations_screen.dart';
import 'intro_screen.dart';
import 'settings_screen.dart';

/// Selected tab of the shell; Media/Files screens set it before popping back.
final ValueNotifier<int> homeTab = ValueNotifier<int>(0);

const List<NavItemData> _items = [
  NavItemData(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chats'),
  NavItemData(Icons.people_outline_rounded, Icons.people_alt_rounded, 'Contacts'),
  NavItemData(Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
  NavItemData(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
];

/// Chats / Contacts / Discover / Settings (design #2 bottom bar).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HomeController>(
      create: (ctx) => HomeController(ctx.read<AppServices>()),
      child: ValueListenableBuilder<int>(
        valueListenable: homeTab,
        builder: (context, tab, _) => Scaffold(
          extendBody: true,
          body: MochiBackground(
            kind: MochiBg.gradient,
            child: IndexedStack(
              index: tab,
              children: const [
                ConversationsScreen(),
                ConversationsScreen(peopleMode: true),
                SizedBox.shrink(),
                SettingsScreen(),
              ],
            ),
          ),
          bottomNavigationBar: GlassNavBar(
            items: _items,
            index: tab,
            onTap: (i) {
              if (i == 2) {
                // Discover = the Love Compatibility landing page
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (ctx) =>
                      IntroScreen(onStart: () => Navigator.of(ctx).pop()),
                ));
                return;
              }
              homeTab.value = i;
            },
          ),
        ),
      ),
    );
  }
}
