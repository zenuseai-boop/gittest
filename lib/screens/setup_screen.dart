import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/phone.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import '../services/app_settings.dart';
import '../widgets/glass_box.dart';
import '../widgets/mochi_background.dart';

/// First-run profile: name, own number, partner number, SMS gateway number.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();
  final _me = TextEditingController();
  final _partner = TextEditingController();
  final _gateway = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _me.dispose();
    _partner.dispose();
    _gateway.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final me = normalizePhone(_me.text);
    final partner = normalizePhone(_partner.text);
    final gw = _gateway.text.trim().isEmpty ? '' : normalizePhone(_gateway.text);
    if (name.isEmpty) return setState(() => _error = 'Enter your name');
    if (!isValidPhone(me)) return setState(() => _error = 'Your number is not valid (+959...)');
    if (!isValidPhone(partner)) return setState(() => _error = 'Partner number is not valid (+959...)');
    if (me == partner) return setState(() => _error = 'Partner must be someone else');
    if (gw.isNotEmpty && !isValidPhone(gw)) return setState(() => _error = 'Gateway number is not valid');
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.read<AppServices>();
    final settings = context.read<AppSettings>();
    try {
      await s.repo.ensureSignedIn();
      await settings.update(
          name: name, myPhone: me, partnerPhone: partner, gatewayNumber: gw);
      await s.repo.upsertProfile(name: name, phone: me, partnerPhone: partner);
      await settings.update(setupDone: true);
      await s.messaging.start(s.repo);
      await s.resume();
      if (mounted) widget.onDone();
    } catch (e) {
      setState(() => _error = 'Setup failed: $e\nCheck your Internet connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController c,
      {TextInputType type = TextInputType.text, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 4),
            child: Text(label, style: mcText(13, w: FontWeight.w800, color: Mc.accent)),
          ),
          GlassBox(
            radius: 18,
            height: 46,
            opacity: 0.5,
            glow: false,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: TextField(
                controller: c,
                keyboardType: type,
                style: mcText(15, w: FontWeight.w700),
                decoration: InputDecoration.collapsed(
                  hintText: hint,
                  hintStyle: mcText(15, w: FontWeight.w600, color: alpha(Mc.accent, 0.5)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MochiBackground(
        kind: MochiBg.gradient,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome', style: mcText(32, w: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 4),
                Text('A private chat for two. Phone numbers are used to match you and to bridge SMS.',
                    style: mcText(14, w: FontWeight.w600, color: const Color(0xFFEDE4FF))),
                const SizedBox(height: 22),
                GlassBox(
                  radius: 28,
                  opacity: 0.45,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _field('Your name', _name, hint: 'Zen'),
                      _field('Your phone number', _me, type: TextInputType.phone, hint: '+959...'),
                      _field('Partner phone number', _partner, type: TextInputType.phone, hint: '+959...'),
                      _field('SMS gateway number (optional now)', _gateway,
                          type: TextInputType.phone, hint: '+1...'),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error!,
                              style: mcText(13, w: FontWeight.w700, color: const Color(0xFFD7263D))),
                        ),
                      GestureDetector(
                        onTap: _busy ? null : _submit,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Mc.black,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          alignment: Alignment.center,
                          child: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : Text('Continue',
                                  style: mcText(17, w: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
