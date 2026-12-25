import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/email/email_sync.dart';
import '../../data/email/mail_source.dart';
import '../../domain/email/alert_email.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';

/// Connects mailboxes so bank alert emails are read (plan §5.4).
class EmailScreen extends ConsumerStatefulWidget {
  const EmailScreen({super.key});

  @override
  ConsumerState<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends ConsumerState<EmailScreen> {
  final TextEditingController _address = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _host = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _done;
  String? _progress;

  /// The form is open although a mailbox is connected.
  bool _adding = false;

  @override
  void dispose() {
    _address.dispose();
    _password.dispose();
    _host.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    try {
      await ref.read(emailSyncProvider).connect(address: _address.text, password: _password.text, host: _host.text);
      _address.clear();
      _password.clear();
      _host.clear();
      ref.invalidate(mailboxesProvider);
      if (mounted) setState(() => _adding = false);
      await _read();
    } on MailProblem catch (e) {
      Haptics.heavy();
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _done = null;
    });
    final int? n = await readMailNow(
      ref,
      force: true,
      onProgress: (int done, int of) {
        if (mounted) setState(() => _progress = 'Reading ${done + 1} of $of…');
      },
    );
    if (!mounted) return;
    refreshTransactions(ProviderScope.containerOf(context, listen: false));
    final List<EmailStatus> boxes = await ref.read(mailboxesProvider.future);
    if (!mounted) return;
    final bool trouble = boxes.any((EmailStatus b) => b.problem != null);
    setState(() {
      _busy = false;
      _progress = null;
      _done = switch (n) {
        null => 'Already reading. This carries on by itself.',
        0 when trouble => null,
        0 => 'Nothing new.',
        _ => 'Read $n ${n == 1 ? 'alert' : 'alerts'}.',
      };
    });
    if (!trouble) await Haptics.success();
  }

  Future<void> _readOlder(EmailStatus b) async {
    final int now = ref.read(clockProvider)();
    final int? since = await showPicker<int>(
      context,
      title: 'How far back?',
      options: <PickerOption<int>>[
        for (final (String label, int from) in <(String, int)>[
          ('6 months', now - 182 * dayMs),
          ('1 year', now - 365 * dayMs),
        ])
          if (from < b.covered! - dayMs)
            PickerOption<int>(value: from, label: label, subtitle: 'From ${fullDateLabel(from)}'),
        const PickerOption<int>(value: 0, label: 'Everything', subtitle: 'Can take several minutes'),
      ],
    );
    if (since == null || !mounted) return;
    await ref.read(emailSyncProvider).askOlder(b.address, since);
    if (mounted) await _read();
  }

  Future<void> _disconnect(EmailStatus b) async {
    Haptics.heavy();
    await ref.read(emailSyncProvider).disconnect(b.address);
    ref.invalidate(mailboxesProvider);
    if (mounted) setState(() => _done = null);
  }

  /// The form, for a new mailbox or for [again] with a new password.
  void _openForm([EmailStatus? again]) => setState(() {
        _address.text = again?.address ?? '';
        _host.text = again == null || again.host == mailHostFor(again.address) ? '' : again.host;
        _password.clear();
        _error = _done = null;
        _adding = true;
      });

  String _how(EmailStatus b) {
    final String read = b.lastOk == null
        ? 'Not read yet'
        : 'Last read ${whenLabel(b.lastOk!, ref.watch(clockProvider)())} · ${b.read} alerts so far';
    final String? back = b.olderSince != null
        ? 'Still reading older emails'
        : switch (b.covered) {
            null => null,
            0 => 'Goes back to the first alert',
            final int c => 'Goes back to ${fullDateLabel(c)}',
          };
    return back == null ? read : '$read\n$back';
  }

  Widget _mailbox(PhoebeTokens t, EmailStatus b) {
    final TextStyle small = PhoebeText.label(t);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RaisedCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(b.address, style: PhoebeText.headline(t)),
            const SizedBox(height: 2),
            Text(_how(b), style: small),
            if (b.problem != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(b.problem!, style: small.copyWith(color: t.caution)),
            ],
            const SizedBox(height: 14),
            if (b.needsUser) ...<Widget>[
              GhostKey(label: 'Enter password again', height: 48, onTap: _busy ? null : () => _openForm(b)),
              const SizedBox(height: 8),
            ] else if (b.covered != null && b.covered != 0 && b.olderSince == null) ...<Widget>[
              GhostKey(label: 'Read older emails', height: 48, onTap: _busy ? null : () => _readOlder(b)),
              const SizedBox(height: 8),
            ],
            GhostKey(label: 'Disconnect', height: 48, onTap: _busy ? null : () => _disconnect(b)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final AsyncValue<List<EmailStatus>> loaded = ref.watch(mailboxesProvider);
    final List<EmailStatus> boxes = loaded.value ?? const <EmailStatus>[];
    final TextStyle small = PhoebeText.label(t);
    final bool form = _adding || (loaded.hasValue && boxes.isEmpty);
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
                Text('Bank emails', style: PhoebeText.title(t)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Reads only alerts from ${alertSenders.join(' and ')}, and only when the bank signed them. '
              'Nothing in your mailbox is changed, not even marked as read.',
              style: small,
            ),
            const SizedBox(height: 16),
            if (form) ...<Widget>[
              PhoebeTextField(
                controller: _address,
                label: 'Email address',
                hint: 'you@gmail.com',
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              PhoebeTextField(controller: _password, label: 'App password', hint: '16 letters', obscure: true),
              const SizedBox(height: 8),
              Text(
                'For Gmail, make one at myaccount.google.com/apppasswords. It needs 2-step verification to be on. '
                'It stays in this phone\'s secure storage.',
                style: small,
              ),
              if (_address.text.contains('@') && mailHostFor(_address.text) != 'imap.gmail.com') ...<Widget>[
                const SizedBox(height: 14),
                PhoebeTextField(controller: _host, label: 'Mail server (optional)', hint: mailHostFor(_address.text)),
              ],
              const SizedBox(height: 20),
              PrimaryKey(label: _busy ? 'Connecting…' : 'Connect', onTap: _busy ? null : _connect),
              if (boxes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                GhostKey(label: 'Cancel', onTap: _busy ? null : () => setState(() => _adding = false)),
              ],
              const SizedBox(height: 8),
              Text('Starts with the last 90 days; you can go further back after that. Payments you already have are not doubled.', style: small),
            ] else if (boxes.isNotEmpty) ...<Widget>[
              for (final EmailStatus b in boxes) _mailbox(t, b),
              const SizedBox(height: 4),
              PrimaryKey(label: _busy ? (_progress ?? 'Reading…') : 'Read now', onTap: _busy ? null : _read),
              const SizedBox(height: 10),
              GhostKey(label: 'Add another mailbox', onTap: _busy ? null : _openForm),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_error!, style: small.copyWith(color: t.caution)),
            ],
            if (_done != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_done!, style: small.copyWith(color: t.textPrimary)),
            ],
          ],
        ),
      ),
    );
  }
}
