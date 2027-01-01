import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/update/app_update.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/sheet.dart';

/// On Home while a newer release waits: one press downloads and installs it.
class UpdateCard extends ConsumerStatefulWidget {
  const UpdateCard({super.key});

  @override
  ConsumerState<UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends ConsumerState<UpdateCard> {
  /// While downloading, how much is here.
  double? _done;
  bool _asking = false;
  String? _error;

  Future<void> _install(AppRelease r) async {
    setState(() {
      _done = 0;
      _error = null;
    });
    String? error;
    try {
      await ref.read(appUpdatesProvider)!.install(
            r,
            onProgress: (double d) {
              // Whole percents only: chunks come far faster than frames.
              if (mounted && (d * 100).floor() != ((_done ?? 0) * 100).floor()) setState(() => _done = d);
            },
            onReady: () {
              if (mounted) {
                setState(() {
                  _done = null;
                  _asking = true;
                });
              }
            },
          );
    } on UpdateException catch (e) {
      error = e.message;
      Haptics.heavy();
    } catch (_) {
      error = 'Something went wrong. Try again.';
      Haptics.heavy();
    }
    if (!mounted) return;
    setState(() {
      _done = null;
      _asking = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final AppRelease? r = ref.watch(appReleaseProvider).value;
    if (r == null) return const SizedBox.shrink();
    final double? done = _done;
    final String caption = _error ??
        (done != null
            ? 'Downloading… ${(done * 100).floor()}%'
            : _asking
                ? 'Tap Update when your phone asks.'
                : 'Version ${r.version} · ${(r.bytes / 1000000).round()} MB');
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: RaisedCard(
        padding: EdgeInsets.fromLTRB(16, 16, 16, r.notes.isEmpty || done != null ? 16 : 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Update available', style: PhoebeText.headline(t)),
                      const SizedBox(height: 2),
                      Text(caption, style: PhoebeText.label(t).copyWith(color: _error == null ? null : t.caution)),
                    ],
                  ),
                ),
                if (done == null) ...<Widget>[
                  const SizedBox(width: 12),
                  // Still there while Android asks, in case its window was lost.
                  SizedBox(
                    width: 112,
                    child: PrimaryKey(label: _error == null ? 'Update' : 'Try again', height: 46, onTap: () => _install(r)),
                  ),
                ],
              ],
            ),
            if (r.notes.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => Haptics.light(),
                    onTap: () => _showNotes(context, r),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: Dim.minTouch),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          "What's new",
                          style: PhoebeText.label(t).copyWith(color: t.accent, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (done != null) ...<Widget>[
              const SizedBox(height: 12),
              ProgressBar(fraction: done, color: t.accent),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _showNotes(BuildContext context, AppRelease r) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext c) => SheetScaffold(
        title: "What's new in ${r.version}",
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.6),
          child: SingleChildScrollView(child: ReleaseNotes(r.notes)),
        ),
      ),
    );

/// The little Markdown release notes use: paragraphs, headings, lists, bold
/// and code. Links show their words.
class ReleaseNotes extends StatelessWidget {
  const ReleaseNotes(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final TextStyle body = PhoebeText.body(t).copyWith(height: 1.45);
    final TextStyle strong = body.copyWith(fontWeight: FontWeight.w600);

    Widget line(String raw) {
      final bool heading = RegExp(r'^#{1,6}\s').hasMatch(raw);
      final bool item = RegExp(r'^\s*[-*]\s').hasMatch(raw);
      final String plain = raw
          .replaceFirst(heading ? RegExp(r'^#{1,6}\s+') : RegExp(r'^\s*[-*]\s+'), '')
          .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (Match m) => m[1]!)
          .replaceAll('`', '');
      final List<String> parts = plain.split('**');
      final Widget words = Text.rich(
        TextSpan(children: <TextSpan>[
          // Every second part was between two pairs of stars.
          for (final (int i, String p) in parts.indexed) TextSpan(text: p, style: heading || i.isOdd ? strong : body),
        ]),
      );
      return Padding(
        padding: EdgeInsets.only(bottom: item ? 6 : 12),
        child: item
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[Text('•  ', style: body), Expanded(child: words)],
              )
            : words,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final String l in text.split('\n'))
          if (l.trim().isNotEmpty) line(l.trim()),
      ],
    );
  }
}
