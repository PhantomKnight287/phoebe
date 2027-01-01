import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../platform/note_capture.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../debug_inbox/debug_inbox_screen.dart';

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
                Expanded(child: Text('Payment notifications', style: PhoebeText.title(t))),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Phoebe can save payment notifications from these apps. It can\'t add them as payments yet, '
              'but they help it learn how. Tap an app to see what it has saved.',
              style: PhoebeText.body(t),
            ),
            const SizedBox(height: 8),
            Text(
              'Only from apps you turn on, and only when money is mentioned. Nothing leaves your phone.',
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
                  Expanded(child: _AppName(a)),
                  const SizedBox(width: 12),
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

/// An app's name and how much was kept from it; opens those notifications.
class _AppName extends ConsumerWidget {
  const _AppName(this.app);
  final NoteApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final List<RawEvent>? kept = ref.watch(appMessagesProvider(app.id)).value;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AppMessagesScreen(origin: app.id, name: app.name)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(app.name, style: PhoebeText.body(t)),
                    Text(
                      switch (kept?.length) { null => '', 0 => 'No notifications yet', 1 => '1 notification', final int n => '$n notifications' },
                      style: PhoebeText.caption(t),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 18, color: t.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
