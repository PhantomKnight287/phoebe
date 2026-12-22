import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/settings_repository.dart';
import '../../platform/app_paths.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/raised.dart';
import '../debug_inbox/debug_inbox_screen.dart';
import '../debug_kitchen_sink/kitchen_sink_screen.dart';

/// Settings. Privacy, SMS capture (M2) and developer tools; IMAP, rules,
/// backup and the rest arrive with their milestones.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final bool allow = ref.watch(allowScreenshotsProvider).asData?.value ?? false;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Semantics(
                  button: true,
                  label: 'Back',
                  child: RaisedSurface(
                    radius: 24,
                    width: Dim.minTouch,
                    height: Dim.minTouch,
                    haptic: HapticKind.selection,
                    onTap: () => Navigator.of(context).pop(),
                    child: Center(child: Icon(LucideIcons.arrowLeft, size: 20, color: t.textPrimary)),
                  ),
                ),
                const SizedBox(width: 12),
                Text('Settings', style: PhoebeText.title(t)),
              ],
            ),
            const SizedBox(height: 20),
            Text('Privacy', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            RaisedCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Allow screenshots', style: PhoebeText.body(t)),
                        Text(
                          'Off hides the app in recent apps and blocks screenshots.',
                          style: PhoebeText.caption(t),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: allow,
                    activeThumbColor: t.onAccentFill,
                    activeTrackColor: t.accentFill,
                    onChanged: (bool v) async {
                      Haptics.selection();
                      await ref
                          .read(settingsRepositoryProvider)
                          .setBool(SettingsRepository.allowScreenshotsKey, v);
                      await AppWindow.setAllowScreenshots(v);
                      ref.invalidate(allowScreenshotsProvider);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Capture', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const _SmsCaptureCard(),
            const SizedBox(height: 24),
            Text('Developer', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _NavRow(
              label: 'Debug inbox',
              caption: 'Messages no parser could read. Copy them to send as samples.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DebugInboxScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _NavRow(
              label: 'Component gallery',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const KitchenSinkScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.label, required this.onTap, this.caption});
  final String label;
  final String? caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedCard(
      onTap: onTap, // RaisedSurface fires the light haptic.
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: PhoebeText.body(t)),
                if (caption != null) Text(caption!, style: PhoebeText.caption(t)),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, size: 18, color: t.textTertiary),
        ],
      ),
    );
  }
}

/// SMS permission and the plan §5.2 historical import.
class _SmsCaptureCard extends ConsumerStatefulWidget {
  const _SmsCaptureCard();

  @override
  ConsumerState<_SmsCaptureCard> createState() => _SmsCaptureCardState();
}

class _SmsCaptureCardState extends ConsumerState<_SmsCaptureCard> {
  bool _busy = false;
  String? _status;

  Future<void> _grant() async {
    try {
      await ref.read(smsBridgeProvider).requestPermission();
    } catch (e) {
      setState(() => _status = 'Could not ask for SMS access: $e');
    }
    ref.invalidate(smsPermissionProvider);
  }

  Future<void> _import() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Importing…';
    });
    String result;
    try {
      final int n = await ref.read(smsHistoryImporterProvider).run();
      result = n == 1 ? 'Queued 1 message.' : 'Queued $n messages.';
      await Haptics.success();
    } catch (e) {
      result = 'Import failed: $e';
      Haptics.heavy();
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _status = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool granted = ref.watch(smsPermissionProvider).asData?.value ?? false;
    final String? status = _status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!granted)
          _NavRow(
            label: 'Allow SMS access',
            caption: 'Reads bank and card alerts only. Messages stay on this phone.',
            onTap: _grant,
          )
        else
          _NavRow(
            label: 'Import past bank SMS',
            caption: status ?? 'Reads alerts already in your inbox. Safe to run again.',
            onTap: _import,
          ),
      ],
    );
  }
}
