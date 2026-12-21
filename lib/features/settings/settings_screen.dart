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
import '../debug_kitchen_sink/kitchen_sink_screen.dart';

/// Settings. M1 holds only privacy and the debug gallery; IMAP, rules,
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
            Text('Developer', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            RaisedCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const KitchenSinkScreen()),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text('Component gallery', style: PhoebeText.body(t))),
                  Icon(LucideIcons.chevronRight, size: 18, color: t.textTertiary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
