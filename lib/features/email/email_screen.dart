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
import '../../ui/widgets/raised.dart';

/// Connects a mailbox so bank alert emails are read (plan §5.4).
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
      _password.clear();
      ref.invalidate(emailStatusProvider);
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
    final int n = await readMailNow(ref, force: true);
    if (!mounted) return;
    refreshTransactions(ProviderScope.containerOf(context, listen: false));
    final EmailStatus s = await ref.read(emailStatusProvider.future);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = s.problem != null ? null : (n == 0 ? 'Nothing new.' : 'Read $n ${n == 1 ? 'alert' : 'alerts'}.');
    });
    if (s.problem == null) await Haptics.success();
  }

  Future<void> _disconnect() async {
    Haptics.heavy();
    await ref.read(emailSyncProvider).disconnect();
    ref.invalidate(emailStatusProvider);
    if (mounted) setState(() => _done = null);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final EmailStatus s = ref.watch(emailStatusProvider).value ?? const EmailStatus();
    final TextStyle small = PhoebeText.label(t);
    final bool form = !s.connected || s.needsUser;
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
              const SizedBox(height: 8),
              Text('Starts with the last 90 days. Payments you already have are not doubled.', style: small),
            ] else ...<Widget>[
              Text(s.address!, style: PhoebeText.headline(t)),
              const SizedBox(height: 2),
              Text(
                s.lastOk == null
                    ? 'Not read yet'
                    : 'Last read ${whenLabel(s.lastOk!, ref.watch(clockProvider)())} · ${s.read} alerts so far',
                style: small,
              ),
              const SizedBox(height: 20),
              PrimaryKey(label: _busy ? 'Reading…' : 'Read now', onTap: _busy ? null : _read),
              const SizedBox(height: 10),
              GhostKey(label: 'Disconnect', onTap: _busy ? null : _disconnect),
            ],
            if ((_error ?? s.problem) != null) ...<Widget>[
              const SizedBox(height: 14),
              Text((_error ?? s.problem)!, style: small.copyWith(color: t.caution)),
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
