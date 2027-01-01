import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/inbox/inbox_processor.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/sheet.dart';
import '../../ui/showcase.dart';

/// Plan §5.3: captured messages no parser handled, so the user can find
/// unknown formats and send samples. Reached from Settings.
class DebugInboxScreen extends ConsumerStatefulWidget {
  const DebugInboxScreen({super.key});

  @override
  ConsumerState<DebugInboxScreen> createState() => _DebugInboxScreenState();
}

class _DebugInboxScreenState extends ConsumerState<DebugInboxScreen> {
  static const List<String> _tabs = <String>['Unhandled', 'Ignored', 'All'];
  static const List<Set<RawStatus>?> _tabStatuses = <Set<RawStatus>?>[
    <RawStatus>{RawStatus.failed, RawStatus.pending},
    <RawStatus>{RawStatus.ignored},
    null,
  ];

  int _tab = 0;
  String? _origin;
  bool _busy = false;

  String? _note;

  Future<void> _retryAll() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _note = null;
    });
    final bool ran = await retryAllNow(ref);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = ran ? null : 'Another run is in progress; try again in a minute.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    final List<String> origins = ref.watch(_originsProvider).value ?? const <String>[];
    final AsyncValue<List<RawEvent>> events = ref.watch(_eventsProvider((_tab, _origin)));

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 0),
              child: Row(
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
                  Expanded(child: Text('Debug inbox', style: PhoebeText.title(t))),
                  RaisedPill(
                    label: _busy ? 'Working…' : 'Retry failed',
                    accent: true,
                    onTap: _busy ? null : _retryAll,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 10, Dim.screenPad, 0),
              child: Text(
                _note ?? _runLine(ref.watch(lastRunProvider).value, now),
                style: PhoebeText.caption(t),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
              child: PhoebeSegmented(
                labels: _tabs,
                selected: _tab,
                onChanged: (int i) => setState(() => _tab = i),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: Dim.minTouch,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
                children: <Widget>[
                  RaisedPill(
                    label: 'All senders',
                    accent: _origin == null,
                    onTap: () => setState(() => _origin = null),
                  ),
                  for (final String o in origins) ...<Widget>[
                    const SizedBox(width: 8),
                    RaisedPill(
                      label: o.isEmpty ? '(no sender)' : o,
                      accent: _origin == o,
                      onTap: () => setState(() => _origin = o),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: switch (events) {
                AsyncData<List<RawEvent>>(:final List<RawEvent> value) when value.isEmpty => Padding(
                    padding: const EdgeInsets.all(Dim.screenPad),
                    child: Text(
                      _tab == 0
                          ? 'Nothing waiting. Every captured message was read or ignored.'
                          : 'No messages here.',
                      style: PhoebeText.body(t).copyWith(color: t.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                AsyncData<List<RawEvent>>(:final List<RawEvent> value) => ListView.separated(
                    padding: const EdgeInsets.fromLTRB(Dim.screenPad, 0, Dim.screenPad, 24),
                    itemCount: value.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext ctx, int i) => _EventCard(event: value[i], now: now),
                  ),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _runLine(RunSummary? r, int now) {
  if (r == null) return 'Not processed yet.';
  final String base = 'Last processed ${whenLabel(r.at, now)}: ${r.processed} messages'
      '${r.failed > 0 ? ', ${r.failed} errors' : ''}.';
  return r.error == null ? base : '$base Stopped: ${r.error}';
}

final StreamProvider<List<String>> _originsProvider = StreamProvider<List<String>>(
  (Ref ref) => ref.watch(rawEventsRepositoryProvider).watchOrigins(),
);

/// Keyed by (tab index, origin) so the family key compares by value.
final _eventsProvider = StreamProvider.family<List<RawEvent>, (int, String?)>(
  (Ref ref, (int, String?) f) => ref
      .watch(rawEventsRepositoryProvider)
      .watch(statuses: _DebugInboxScreenState._tabStatuses[f.$1], origin: f.$2),
);

/// Everything kept from one sender, newest first.
final appMessagesProvider = StreamProvider.autoDispose.family<List<RawEvent>, String>(
  (Ref ref, String origin) => ref.watch(rawEventsRepositoryProvider).watch(origin: origin),
);

/// The notifications Phoebe kept from one payment app.
class AppMessagesScreen extends ConsumerWidget {
  const AppMessagesScreen({super.key, required this.origin, required this.name});
  final String origin;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    final List<RawEvent>? all = ref.watch(appMessagesProvider(origin)).value;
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
                Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t))),
              ],
            ),
            const SizedBox(height: 20),
            if (all != null && all.isEmpty)
              Text(
                'No notifications from $name yet. Phoebe saves the ones about money you paid or received.',
                style: PhoebeText.body(t).copyWith(color: t.textSecondary),
              ),
            for (final RawEvent e in all ?? const <RawEvent>[])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EventCard(event: e, now: now),
              ),
          ],
        ),
      ),
    );
  }
}

String _statusNote(RawEvent e) => switch (e.status) {
      RawStatus.failed => e.error ?? 'Failed',
      RawStatus.pending => 'Waiting to be processed',
      RawStatus.ignored => e.parserId ?? 'Ignored',
      RawStatus.parsed => e.parserId ?? 'Parsed',
    };

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.now});
  final RawEvent event;
  final int now;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      accentEdge: event.status == RawStatus.failed,
      onTap: () => _showEvent(context, event, now), // light haptic from RaisedSurface
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  event.origin.isEmpty ? '(no sender)' : event.origin,
                  style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600, color: t.textPrimary),
                ),
              ),
              Text(whenLabel(event.receivedAt, now), style: PhoebeText.caption(t)),
            ],
          ),
          const SizedBox(height: 6),
          Text(showText(_words(event)), maxLines: 3, overflow: TextOverflow.ellipsis, style: PhoebeText.body(t)),
          const SizedBox(height: 6),
          Text(
            _statusNote(event),
            style: PhoebeText.caption(t).copyWith(
              color: event.status == RawStatus.failed ? t.caution : t.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A notification or an email can say the most in its title.
String _words(RawEvent e) => e.title.isEmpty ? e.body : '${e.title}\n${e.body}';

/// What "Copy message" puts on the clipboard: enough to write a fixture.
String sampleText(RawEvent e) {
  final String when = DateFormat("yyyy-MM-dd'T'HH:mm:ss'+05:30'").format(istWall(e.receivedAt));
  return 'Source: ${e.source.name}\nFrom: ${e.origin}\nReceived: $when\n${e.title.isEmpty ? '' : 'Title: ${e.title}\n'}\n${e.body}';
}

Future<void> _showEvent(BuildContext context, RawEvent e, int now) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => Consumer(
      builder: (BuildContext ctx, WidgetRef ref, _) {
        final PhoebeTokens t = ctx.tokens;
        return SheetScaffold(
          title: e.origin.isEmpty ? '(no sender)' : e.origin,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('${e.source.name.toUpperCase()} · ${whenLabel(e.receivedAt, now)}', style: PhoebeText.caption(t)),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.4),
                child: SingleChildScrollView(child: SelectableText(showText(_words(e)), style: PhoebeText.body(t))),
              ),
              const SizedBox(height: 12),
              Text(
                _statusNote(e),
                style: PhoebeText.caption(t).copyWith(
                  color: e.status == RawStatus.failed ? t.caution : t.textTertiary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  if (e.status != RawStatus.parsed) ...<Widget>[
                    Expanded(
                      child: GhostKey(
                        label: 'Try again',
                        onTap: () async {
                          final bool ran =
                              await ref.read(inboxProcessorProvider).whenFree((InboxProcessor p) => p.reprocessOne(e.id));
                          if (!ctx.mounted) return;
                          final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(ctx);
                          Navigator.of(ctx).pop();
                          if (!ran) {
                            messenger?.showSnackBar(SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: t.surface,
                              content: Text('Another run is still busy; try again in a minute.', style: PhoebeText.body(t)),
                            ));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: PrimaryKey(
                      label: 'Copy message',
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: sampleText(e)));
                        await Haptics.success();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
