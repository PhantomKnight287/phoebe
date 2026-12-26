import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_file.dart';
import '../../data/backup/backup_service.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';

/// A copy of everything, locked with the user's password, in a file of
/// theirs; and back again.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _again = TextEditingController();
  final TextEditingController _restorePassword = TextEditingController();
  bool _changing = false;

  /// A backup was picked and waits for its password.
  bool _picked = false;
  BackupInfo? _found;

  /// What is going on; nothing can be tapped meanwhile.
  String? _busy;
  String? _error;
  String? _done;

  BackupService get _backup => ref.read(backupServiceProvider)!;

  @override
  void dispose() {
    if (_picked) _service?.dropPicked();
    _password.dispose();
    _again.dispose();
    _restorePassword.dispose();
    super.dispose();
  }

  BackupService? _service;

  @override
  void initState() {
    super.initState();
    _service = ref.read(backupServiceProvider); // `dispose` cannot ask any more.
  }

  Future<void> _run(String what, Future<void> Function() work) async {
    if (_busy != null) return;
    setState(() {
      _busy = what;
      _error = _done = null;
    });
    try {
      await work();
    } on BackupProblem catch (e) {
      _fail(e.message);
    } on PlatformException catch (e) {
      _fail(e.message ?? 'That did not work.');
    } catch (_) {
      _fail('That did not work. Nothing was changed.');
    } finally {
      if (mounted) {
        setState(() => _busy = null);
        ref.invalidate(backupStateProvider);
      }
    }
  }

  void _fail(String why) {
    Haptics.heavy();
    if (mounted) setState(() => _error = why);
  }

  Future<bool> _isOwner(String why) async {
    if (await ref.read(authenticatorProvider).authenticate(why)) return true;
    _fail('Not confirmed, so nothing was changed.');
    return false;
  }

  Future<void> _save() => _run('Backing up…', () async {
        await _backup.now();
        await Haptics.success();
        if (mounted) setState(() => _done = 'Backed up and checked.');
      });

  Future<void> _setPassword({required bool first}) async {
    final String p = _password.text.trim();
    if (p.length < BackupService.shortest) return _fail('Use at least ${BackupService.shortest} characters.');
    if (p != _again.text.trim()) return _fail('The two passwords are not the same.');
    if (!await _isOwner('Set the backup password')) return;
    await _backup.setPassword(p);
    if (!mounted) return;
    setState(() {
      _changing = false;
      _password.clear();
      _again.clear();
    });
    ref.invalidate(backupStateProvider);
    // The file still has the old password until it is written again.
    first ? await _choosePlace(firstTime: true) : await _save();
  }

  Future<void> _choosePlace({bool firstTime = false}) async {
    if (!firstTime && !await _isOwner('Choose where backups go')) return;
    bool chosen = false;
    await _run('Choosing a place…', () async => chosen = await _backup.choosePlace());
    if (!chosen || !mounted) return;
    if (firstTime) await _backup.setWeekly(true);
    await _save();
  }

  Future<void> _pick() async {
    if (!await _isOwner('Restore a backup')) return;
    await _run('Opening…', () async {
      final bool got = await _backup.pick();
      if (mounted) {
        setState(() {
          _picked = got;
          _found = null;
        });
      }
    });
  }

  Future<void> _look() => _run('Checking…', () async {
        final BackupInfo i = await _backup.look(_restorePassword.text);
        await Haptics.success();
        if (mounted) setState(() => _found = i);
      });

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final BackupState? s = ref.watch(backupStateProvider).value;
    final int now = ref.watch(clockProvider)();
    final bool idle = _busy == null;
    return PopScope(
      canPop: idle,
      child: Scaffold(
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
                      onTap: idle ? () => Navigator.of(context).pop() : null,
                      child: Center(child: Icon(LucideIcons.arrowLeft, size: 20, color: t.textPrimary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Backup', style: PhoebeText.title(t)),
                ],
              ),
              const SizedBox(height: 20),
              if (s != null) ...<Widget>[
                if (!s.hasPassword || _changing)
                  ..._passwordForm(t, first: !s.isSetUp)
                else if (s.place == null)
                  ..._placeForm(t)
                else
                  ..._status(t, s, now),
                if (_busy != null || _error != null || _done != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Text(
                    _busy ?? _error ?? _done!,
                    style: PhoebeText.label(t).copyWith(color: _busy == null && _error != null ? t.caution : t.textPrimary),
                  ),
                ],
                const SizedBox(height: 28),
                Divider(height: 1, color: t.edge),
                const SizedBox(height: 20),
                ..._restore(t, s, now),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _passwordForm(PhoebeTokens t, {required bool first}) => <Widget>[
        Text(
          first
              ? 'Everything in Phoebe, in one locked file. Keep it in Google Drive or anywhere you like, and a lost phone loses nothing.'
              : 'The backup file is locked again with the new password.',
          style: PhoebeText.body(t),
        ),
        const SizedBox(height: 18),
        PhoebeTextField(
          controller: _password,
          label: 'Backup password',
          obscure: true,
          help: 'Write it down somewhere safe. Without it nobody can open the backup, not even you.',
        ),
        const SizedBox(height: 16),
        PhoebeTextField(controller: _again, label: 'The same again', obscure: true),
        const SizedBox(height: 18),
        PrimaryKey(
          label: first ? 'Choose where to save it' : 'Change password',
          onTap: _busy == null ? () => _setPassword(first: first) : null,
        ),
        if (!first) ...<Widget>[
          const SizedBox(height: 10),
          GhostKey(label: 'Cancel', onTap: () => setState(() => _changing = false)),
        ],
      ];

  List<Widget> _placeForm(PhoebeTokens t) => <Widget>[
        Text('Your password is set. Now choose where the backup goes, such as Google Drive.', style: PhoebeText.body(t)),
        const SizedBox(height: 18),
        PrimaryKey(label: 'Choose where to save it', onTap: _busy == null ? () => _choosePlace(firstTime: true) : null),
      ];

  List<Widget> _status(PhoebeTokens t, BackupState s, int now) {
    final TextStyle small = PhoebeText.caption(t);
    return <Widget>[
      Text(
        s.lastAt == null ? 'Not backed up yet' : 'Last backup: ${whenLabel(s.lastAt!, now)}',
        style: PhoebeText.headline(t),
      ),
      const SizedBox(height: 2),
      Text(
        <String>[s.place!, if (s.lastPayments != null) '${s.lastPayments} payments'].join(' · '),
        style: small,
      ),
      if (s.problem != null) ...<Widget>[
        const SizedBox(height: 8),
        Text(s.problem!, style: small.copyWith(color: t.caution)),
      ],
      const SizedBox(height: 16),
      PrimaryKey(label: 'Back up now', onTap: _busy == null ? _save : null),
      const SizedBox(height: 14),
      RaisedCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Every week', style: PhoebeText.body(t)),
                  Text(
                    s.placeLasts
                        ? 'Keeps that file up to date by itself.'
                        : 'That place does not let Phoebe save there again. Choose another for this.',
                    style: small,
                  ),
                ],
              ),
            ),
            Switch(
              value: s.weekly && s.placeLasts,
              activeThumbColor: t.onAccentFill,
              activeTrackColor: t.accentFill,
              onChanged: s.placeLasts
                  ? (bool v) async {
                      Haptics.selection();
                      await _backup.setWeekly(v);
                      ref.invalidate(backupStateProvider);
                    }
                  : null,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      GhostKey(label: 'Save somewhere else', onTap: _busy == null ? _choosePlace : null),
      const SizedBox(height: 10),
      GhostKey(label: 'Change password', onTap: _busy == null ? () => setState(() => _changing = true) : null),
    ];
  }

  List<Widget> _restore(PhoebeTokens t, BackupState s, int now) {
    final BackupInfo? found = _found;
    return <Widget>[
      Text('Restore', style: PhoebeText.headline(t)),
      const SizedBox(height: 6),
      if (!_picked) ...<Widget>[
        Text('Replaces what is in Phoebe with a backup, on this phone or a new one.', style: PhoebeText.caption(t)),
        const SizedBox(height: 12),
        GhostKey(label: 'Open a backup', onTap: _busy == null ? _pick : null),
        if (s.canGoBack) ...<Widget>[
          const SizedBox(height: 10),
          GhostKey(
            label: 'Go back to before the last restore',
            onTap: _busy == null
                ? () async {
                    if (await _isOwner('Go back to before the restore')) await _run('Going back…', _backup.goBack);
                  }
                : null,
          ),
        ],
      ] else if (found == null) ...<Widget>[
        PhoebeTextField(controller: _restorePassword, label: 'Password of that backup', obscure: true),
        const SizedBox(height: 14),
        PrimaryKey(label: 'Open', onTap: _busy == null ? _look : null),
      ] else ...<Widget>[
        Text(
          'From ${whenLabel(found.at, now)}: ${found.payments} payments in ${found.accounts} accounts.',
          style: PhoebeText.body(t),
        ),
        const SizedBox(height: 6),
        Text(
          'It takes the place of everything in Phoebe now. You can go back afterwards. '
          'For bank emails, enter your app password again.',
          style: PhoebeText.caption(t),
        ),
        const SizedBox(height: 14),
        PrimaryKey(
          label: 'Restore and restart',
          onTap: _busy == null ? () => _run('Restoring…', () => _backup.restore(_restorePassword.text)) : null,
        ),
      ],
      if (_picked) ...<Widget>[
        const SizedBox(height: 10),
        GhostKey(
          label: 'Cancel',
          onTap: _busy == null
              ? () {
                  _backup.dropPicked();
                  setState(() {
                    _picked = false;
                    _found = null;
                    _restorePassword.clear();
                  });
                }
              : null,
        ),
      ],
    ];
  }
}
