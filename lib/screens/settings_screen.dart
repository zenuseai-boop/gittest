import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/phone.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import '../services/app_settings.dart';
import '../services/connectivity_service.dart';
import '../widgets/glass_box.dart';

/// Settings tab: profile, bridge mode, gateway, keyboard.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _gateway;

  @override
  void initState() {
    super.initState();
    _gateway =
        TextEditingController(text: context.read<AppSettings>().gatewayNumber);
  }

  @override
  void dispose() {
    _gateway.dispose();
    super.dispose();
  }

  Widget _card(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GlassBox(
          radius: 24,
          opacity: 0.45,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: mcText(16, w: FontWeight.w900)),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final conn = context.watch<ConnectivityService>();
    final s = context.read<AppServices>();
    final demo = s.repo.isDemo;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
        children: [
          Text('Settings',
              style: mcText(30, w: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 14),
          if (demo)
            _card('Preview mode', [
              Text(
                'Firebase is not configured, so you are looking at demo data. See README.md to connect Firebase.',
                style: mcText(13.5, w: FontWeight.w600, color: Mc.muted),
              ),
            ]),
          _card('Profile', [
            Text(settings.name.isEmpty ? '-' : settings.name,
                style: mcText(15, w: FontWeight.w800)),
            Text('Me: ${settings.myPhone.isEmpty ? '-' : settings.myPhone}',
                style: mcText(13.5, w: FontWeight.w600, color: Mc.muted)),
            Text(
                'Partner: ${settings.partnerPhone.isEmpty ? '-' : settings.partnerPhone}',
                style: mcText(13.5, w: FontWeight.w600, color: Mc.muted)),
          ]),
          _card('Connection', [
            Row(
              children: [
                Icon(Icons.circle,
                    size: 12, color: conn.online ? Mc.online : Colors.redAccent),
                const SizedBox(width: 8),
                Text(conn.online ? 'Internet reachable' : 'No Internet',
                    style: mcText(14, w: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            for (final m in BridgeMode.values)
              RadioListTile<BridgeMode>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: Mc.violet,
                value: m,
                // ignore: deprecated_member_use
                groupValue: settings.mode,
                // ignore: deprecated_member_use
                onChanged: (v) => settings.update(mode: v),
                title: Text(
                  switch (m) {
                    BridgeMode.auto => 'Auto (switch to SMS when offline)',
                    BridgeMode.forceSms => 'Always SMS bridge',
                    BridgeMode.forceInternet => 'Always Internet',
                  },
                  style: mcText(14, w: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 8),
            Text('SMS gateway number',
                style: mcText(13, w: FontWeight.w800, color: Mc.accent)),
            const SizedBox(height: 4),
            GlassBox(
              radius: 16,
              height: 42,
              opacity: 0.5,
              glow: false,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: TextField(
                  controller: _gateway,
                  keyboardType: TextInputType.phone,
                  style: mcText(14.5, w: FontWeight.w700),
                  onSubmitted: (v) => settings.update(
                      gatewayNumber: v.trim().isEmpty ? '' : normalizePhone(v)),
                  decoration: InputDecoration.collapsed(
                      hintText: '+1... (Twilio / relay phone)',
                      hintStyle: mcText(14.5,
                          w: FontWeight.w600, color: alpha(Mc.accent, 0.5))),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => settings.update(
                    gatewayNumber: _gateway.text.trim().isEmpty
                        ? ''
                        : normalizePhone(_gateway.text)),
                child: const Text('Save gateway number'),
              ),
            ),
            if (s.isAndroid)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    await [Permission.sms, Permission.notification].request();
                  },
                  child: const Text('Grant SMS & notification permission'),
                ),
              ),
          ]),
          _card('Keyboard', [
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: Mc.violet,
              value: settings.mochiKeyboard,
              onChanged: (v) => settings.update(mochiKeyboard: v),
              title: Text('Mochi keyboard', style: mcText(14, w: FontWeight.w700)),
              subtitle: Text('Turn off to use the system keyboard (Burmese).',
                  style: mcText(12.5, w: FontWeight.w600, color: Mc.muted)),
            ),
          ]),
          _card('About', [
            Text('$kAppName 1.0.0',
                style: mcText(14, w: FontWeight.w700, color: Mc.muted)),
          ]),
        ],
      ),
    );
  }
}
