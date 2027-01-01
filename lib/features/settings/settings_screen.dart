import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_service.dart';
import '../../data/email/email_sync.dart';
import '../../data/notify/category_notifier.dart';
import '../../data/repositories/settings_repository.dart';
import '../../platform/app_paths.dart';
import '../../platform/home_widgets.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../data/csv_export.dart';
import '../../data/db/erase.dart';
import '../../data/inbox/axio_import.dart';
import '../../domain/time.dart';
import '../backup/backup_screen.dart';
import '../categories/categories_screen.dart';
import '../debug_inbox/debug_inbox_screen.dart';
import '../email/email_screen.dart';
import '../notes/note_apps_screen.dart';
import '../rules/rules_screen.dart';
import '../transactions/note_sheet.dart';
import '../debug_kitchen_sink/kitchen_sink_screen.dart';
import '../../ui/showcase.dart';

/// Settings. Privacy, SMS capture (M2) and developer tools; IMAP, rules,
/// backup and the rest arrive with their milestones.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final bool allow = ref.watch(allowScreenshotsProvider).value ?? false;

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
            const SizedBox(height: 10),
            const _ShowcaseSwitch(),
            const SizedBox(height: 24),
            Text('Organise', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _NavRow(
              label: 'Categories',
              caption: 'Add your own, rename, recolour or remove.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _NavRow(
              label: 'Rules',
              caption: 'Who always goes in which category.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RulesScreen()),
              ),
            ),
            const SizedBox(height: 24),
            Text('Capture', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const _SmsCaptureCard(),
            const _NotesPermissionRow(),
            const SizedBox(height: 10),
            const _RemindersSwitch(),
            const SizedBox(height: 10),
            const _EmailRow(),
            const SizedBox(height: 10),
            const _OwnVpasRow(),
            const SizedBox(height: 10),
            const _WidgetsRow(),
            const SizedBox(height: 10),
            const _AxioImportCard(),
            const SizedBox(height: 24),
            Text('Data', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const _BackupRow(),
            const SizedBox(height: 10),
            const ExportRow(),
            const SizedBox(height: 10),
            const _EraseCard(),
            const SizedBox(height: 24),
            Text('Developer', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _NavRow(
              label: 'Payment notifications',
              caption: 'See what your payment apps have sent. Not added as payments yet.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const NoteAppsScreen()),
              ),
            ),
            const SizedBox(height: 10),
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

/// Hides every amount, for showing the app to someone.
class _ShowcaseSwitch extends ConsumerWidget {
  const _ShowcaseSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    return RaisedCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Showcase mode', style: PhoebeText.body(t)),
                Text(
                  'Hides every amount, so you can show the app to someone. Names and charts stay.',
                  style: PhoebeText.caption(t),
                ),
              ],
            ),
          ),
          Switch(
              value: Showcase.on.value,
              activeThumbColor: t.onAccentFill,
              activeTrackColor: t.accentFill,
              onChanged: (bool v) async {
                Haptics.selection();
                // Hidden at once; the rest can take its time.
                Showcase.on.value = v;
                await ref.read(settingsRepositoryProvider).setBool(SettingsRepository.showcaseKey, v);
                await updateHomeWidgets(ref.read(databaseProvider));
                if (context.mounted) await syncCategoryNotes(ref);
              },
            ),
        ],
      ),
    );
  }
}

/// Payments as a spreadsheet. Unlike a backup it is not locked, so it needs
/// the fingerprint and says so.
class ExportRow extends ConsumerStatefulWidget {
  const ExportRow({super.key});

  @override
  ConsumerState<ExportRow> createState() => _ExportRowState();
}

class _ExportRowState extends ConsumerState<ExportRow> {
  String? _status;
  bool _busy = false;

  Future<void> _export() async {
    if (_busy) return;
    final MonthRange now = MonthRange.containing(ref.read(clockProvider)());
    final MonthRange last = now.previous;
    final (String, int?, int?)? range = await showPicker<(String, int?, int?)>(
      context,
      title: 'Which payments?',
      options: <PickerOption<(String, int?, int?)>>[
        for (final (String label, String name, int? from, int? to) in <(String, String, int?, int?)>[
          ('${now.label} ${now.year}', '${now.label} ${now.year}', now.start, now.end),
          ('${last.label} ${last.year}', '${last.label} ${last.year}', last.start, last.end),
          ('All of ${now.year}', '${now.year}', MonthRange(now.year, 1).start, MonthRange(now.year + 1, 1).start),
          ('Everything', 'all', null, null),
        ])
          PickerOption<(String, int?, int?)>(value: (name, from, to), label: label),
        const PickerOption<(String, int?, int?)>(value: ('', null, null), label: 'Choose the days…'),
      ],
    );
    if (range == null || !mounted) return;
    var (String name, int? from, int? to) = range;
    if (name.isEmpty) {
      final DateTime today = istWall(ref.read(clockProvider)());
      final DateTimeRange? days = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2015),
        lastDate: DateTime(today.year, today.month, today.day),
      );
      if (days == null || !mounted) return;
      from = fromIst(days.start.year, days.start.month, days.start.day);
      to = fromIst(days.end.year, days.end.month, days.end.day) + dayMs;
      name = '${fullDateLabel(from)} to ${fullDateLabel(to - dayMs)}';
    }
    if (!await ref.read(authenticatorProvider).authenticate('Export your payments') || !mounted) return;
    setState(() => _busy = true);
    String result;
    try {
      final ({Uint8List bytes, int count}) f =
          await exportCsv(ref.read(transactionsRepositoryProvider), from: from, to: to);
      if (f.count == 0) {
        result = 'No payments in that time.';
      } else if (await ref.read(fileSaverProvider).save(name: 'Phoebe payments $name.csv', mime: 'text/csv', bytes: f.bytes)) {
        result = 'Saved ${f.count} ${f.count == 1 ? 'payment' : 'payments'}. Anyone with the file can read it.';
        await Haptics.success();
      } else {
        result = 'Not saved.';
      }
    } catch (_) {
      Haptics.heavy();
      result = 'The file could not be saved there.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _status = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _NavRow(
        label: 'Export as a spreadsheet',
        caption: _status ?? 'A CSV file for Excel or Google Sheets. It is not locked.',
        onTap: _export,
      );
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

/// Bank emails (plan §5.4): set up, or how it is going.
class _EmailRow extends ConsumerWidget {
  const _EmailRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<EmailStatus> boxes = ref.watch(mailboxesProvider).value ?? const <EmailStatus>[];
    final String? problem = boxes.map((EmailStatus b) => b.problem).nonNulls.firstOrNull;
    return _NavRow(
      label: 'Bank emails',
      caption: boxes.isEmpty
          ? 'For payments your bank no longer sends an SMS for.'
          : (problem ?? 'Reading ${boxes.length == 1 ? boxes.single.address : '${boxes.length} mailboxes'}'),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmailScreen())),
    );
  }
}

/// Puts one of the widgets on the home screen.
class _WidgetsRow extends ConsumerWidget {
  const _WidgetsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _NavRow(
        label: 'Home screen widgets',
        caption: 'Spending, budget and quick add. Never income or balances.',
        onTap: () async {
          final String? w = await showPicker<String>(
            context,
            title: 'Add a widget',
            options: <PickerOption<String>>[
              for (final MapEntry<String, String> e in homeWidgetNames.entries)
                PickerOption<String>(value: e.key, label: e.value),
            ],
          );
          if (w == null) return;
          await updateHomeWidgets(ref.read(databaseProvider));
          await placeHomeWidget(w);
        },
      );
}

/// Payments to these are transfers, not spending (plan §6.1).
class _OwnVpasRow extends ConsumerWidget {
  const _OwnVpasRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<String> own = ref.watch(ownVpasProvider).value ?? const <String>{};
    return _NavRow(
      label: 'Your UPI IDs',
      caption: own.isEmpty ? 'Payments to your own IDs will count as transfers, not spending.' : own.join(', '),
      onTap: () async {
        final String? v = await showNoteEditor(
          context,
          own.join(', '),
          title: 'Your UPI IDs',
          hint: 'name@bank, separated by commas',
          saveLabel: 'Save',
        );
        if (v == null) return;
        await ref.read(transfersRepositoryProvider).setOwnVpas(v);
        ref.invalidate(ownVpasProvider);
        await ref.read(transfersRepositoryProvider).apply();
        await Haptics.success();
      },
    );
  }
}

/// "What was this?" notifications, on or off.
class _RemindersSwitch extends ConsumerWidget {
  const _RemindersSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final bool on = ref.watch(categoryRemindersProvider).value ?? true;
    return RaisedCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Ask about unknown payments', style: PhoebeText.body(t)),
                Text('One notification each. Swipe it away and it stays away.', style: PhoebeText.caption(t)),
              ],
            ),
          ),
          Switch(
            value: on,
            activeThumbColor: t.onAccentFill,
            activeTrackColor: t.accentFill,
            onChanged: (bool v) async {
              Haptics.selection();
              await ref.read(settingsRepositoryProvider).setBool(CategoryNotifier.enabledKey, v);
              ref.invalidate(categoryRemindersProvider);
              await syncCategoryNotes(ref);
            },
          ),
        ],
      ),
    );
  }
}

/// Shown only while notifications are off (plan §7.4).
class _NotesPermissionRow extends ConsumerWidget {
  const _NotesPermissionRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(notesEnabledProvider).value ?? true) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: _NavRow(
        label: 'Allow notifications',
        caption: 'Off. Phoebe asks what a payment was when it cannot tell. '
            'If nothing happens, turn them on in Android settings.',
        onTap: () async {
          await ref.read(requestNotesPermissionProvider)();
          ref.invalidate(notesEnabledProvider);
          await syncCategoryNotes(ref);
        },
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
      final ({int queued, bool processed}) r = await ref.read(smsHistoryImporterProvider).run();
      final String n = r.queued == 1 ? '1 message' : '${r.queued} messages';
      result = r.processed
          ? 'Imported $n.'
          : 'Found $n. Another run is still busy; they will show once it finishes.';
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
    final bool granted = ref.watch(smsPermissionProvider).value ?? false;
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

/// Import an Axio expense report CSV. Rows that match transactions already
/// captured from SMS are merged, so nothing is counted twice.
class _AxioImportCard extends ConsumerStatefulWidget {
  const _AxioImportCard();

  @override
  ConsumerState<_AxioImportCard> createState() => _AxioImportCardState();
}

class _AxioImportCardState extends ConsumerState<_AxioImportCard> {
  bool _busy = false;
  String? _status;

  Future<void> _import() async {
    if (_busy) return;
    final String? text;
    try {
      text = await ref.read(textFilePickerProvider).pickText();
    } catch (e) {
      setState(() => _status = 'Could not open the file: $e');
      return;
    }
    if (text == null || !mounted) return;
    setState(() {
      _busy = true;
      _status = 'Importing…';
    });
    String result;
    try {
      final AxioImportSummary s = await importAxioCsv(ref.read(inboxProcessorProvider), text);
      result = s.describe();
      await Haptics.success();
    } on FormatException {
      result = 'That file is not an Axio expense report.';
      Haptics.heavy();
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
  Widget build(BuildContext context) => _NavRow(
        label: 'Import Axio export',
        caption: _status ??
            'The CSV from Axio\'s expense report. Payments Phoebe already has are matched, not doubled.',
        onTap: _import,
      );
}

/// "Erase all data": confirm, then fingerprint or screen lock, then wipe.
class _BackupRow extends ConsumerWidget {
  const _BackupRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BackupState? s = ref.watch(backupStateProvider).value;
    final int now = ref.watch(clockProvider)();
    return _NavRow(
      label: 'Backup and restore',
      caption: s == null || !s.isSetUp
          ? 'Not set up. Everything is only on this phone.'
          : s.problem ?? (s.lastAt == null ? 'Not backed up yet.' : 'Last backup: ${whenLabel(s.lastAt!, now)}.'),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackupScreen())),
    );
  }
}

class _EraseCard extends ConsumerStatefulWidget {
  const _EraseCard();

  @override
  ConsumerState<_EraseCard> createState() => _EraseCardState();
}

class _EraseCardState extends ConsumerState<_EraseCard> {
  String? _status;
  bool _busy = false;

  Future<void> _erase() async {
    if (_busy) return;
    Haptics.heavy();
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Erase everything?'),
        content: const Text(
          'Deletes every transaction, account, category you made, note, import and captured message '
          'from Phoebe. A backup file you saved stays where it is. The SMS on your phone are not touched, and you can import them again. '
          'This cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Erase')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final bool ok = await ref.read(authenticatorProvider).authenticate('Confirm erasing all Phoebe data');
    if (!mounted) return;
    if (!ok) {
      Haptics.heavy();
      setState(() => _status = 'Not erased: authentication failed.');
      return;
    }
    setState(() => _busy = true);
    try {
      // The mailbox passwords live outside the database.
      await ref.read(mailPasswordProvider).clearAll();
      await eraseAllData(ref.read(databaseProvider), ref.read(rawInboxProvider));
      await ref.read(logoStoreProvider)?.clear();
      await ref.read(photoStoreProvider)?.clear();
      await ref.read(backupServiceProvider)?.forget();
      ref.invalidate(backupStateProvider);
      ref.invalidate(logoProvider);
      Showcase.on.value = false; // Its setting went too.
      ref.invalidate(mailboxesProvider);
      ref.invalidate(lastRunProvider);
      ref.invalidate(smsPermissionProvider);
      await Haptics.success();
      if (mounted) setState(() => _status = 'Everything was erased.');
    } catch (e) {
      Haptics.heavy();
      if (mounted) setState(() => _status = 'Erase failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _NavRow(
        label: 'Erase all data',
        caption: _status ?? (_busy ? 'Erasing…' : 'Start fresh. Needs your fingerprint or screen lock.'),
        onTap: _erase,
      );
}
