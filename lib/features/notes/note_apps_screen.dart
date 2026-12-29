import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/note_capture.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';

/// Which payment apps' notifications Phoebe keeps.
class NoteAppsScreen extends ConsumerStatefulWidget {
  const NoteAppsScreen({super.key});

  @override
  ConsumerState<NoteAppsScreen> createState() => _NoteAppsScreenState();
}

class _NoteAppsScreenState extends ConsumerState<NoteAppsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from Android's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) ref.invalidate(noteAccessProvider);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool? allowed = ref.watch(noteAccessProvider).value;
    final List<NoteApp> apps = ref.watch(noteAppsProvider).value ?? const <NoteApp>[];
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
                Expanded(child: Text('Payment apps', style: PhoebeText.title(t))),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Phoebe can keep the payment notifications of these apps. It cannot turn them into payments yet: '
              'they collect in the Debug inbox, as the examples it needs to learn from.',
              style: PhoebeText.body(t),
            ),
            const SizedBox(height: 8),
            Text(
              'Only the apps you switch on, and only notifications about an amount paid or received. '
              'They stay on this phone.',
              style: PhoebeText.caption(t),
            ),
            if (allowed == false) ...<Widget>[
              const SizedBox(height: 18),
              PrimaryKey(
                label: 'Allow in Android settings',
                onTap: () => ref.read(noteCaptureProvider).openSettings(),
              ),
            ],
            const SizedBox(height: 14),
            for (final NoteApp a in apps)
              Row(
                children: <Widget>[
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 54),
                      child: Align(alignment: Alignment.centerLeft, child: Text(a.name, style: PhoebeText.body(t))),
                    ),
                  ),
                  Switch(
                    value: a.on && allowed == true,
                    activeThumbColor: t.onAccentFill,
                    activeTrackColor: t.accentFill,
                    onChanged: allowed != true
                        ? null
                        : (bool v) async {
                            Haptics.selection();
                            await ref.read(noteCaptureProvider).set(a.id, on: v);
                            ref.invalidate(noteAppsProvider);
                          },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
