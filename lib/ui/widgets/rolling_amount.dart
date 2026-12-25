import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'amounts.dart';

/// Typed digits with Indian commas: "123456.5" -> "1,23,456.5". A bare or
/// trailing decimal point is kept, since the user is still typing.
String groupTyped(String raw) {
  if (raw.isEmpty) return '0';
  final int dot = raw.indexOf('.');
  final String whole = dot < 0 ? raw : raw.substring(0, dot);
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < whole.length; i++) {
    if (i > 0 && _commaBefore(whole.length - i)) out.write(',');
    out.write(whole[i]);
  }
  return '$out${dot < 0 ? '' : raw.substring(dot)}';
}

/// Whether a comma stands before the last [n] whole digits.
bool _commaBefore(int n) => n >= 3 && (n - 3).isEven;

/// The amount being typed. Each digit pops in and settles, deleted ones
/// tumble out, the rest glide aside, and a refused key ([shakes] goes up)
/// shakes the lot. All of it stops when Android's animations are off.
class RollingAmount extends StatefulWidget {
  const RollingAmount({super.key, required this.raw, required this.style, this.shakes = 0});

  /// Digits and at most one point, as typed; empty shows a faint 0.
  final String raw;
  final TextStyle style;
  final int shakes;

  @override
  State<RollingAmount> createState() => _RollingAmountState();
}

class _Slot {
  _Slot(this.id, this.char, {this.faint = false});
  final int id;
  final String char;
  final bool faint;
  bool leaving = false;

  /// Where it stands; a leaving one keeps its last place.
  double x = 0;
}

class _RollingAmountState extends State<RollingAmount> with SingleTickerProviderStateMixin {
  static const Duration _glide = Duration(milliseconds: 200);

  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
  final List<_Slot> _digits = <_Slot>[];

  /// Commas by how many digits follow, so each stays itself while it moves.
  final Map<int, _Slot> _commas = <int, _Slot>{};
  final List<_Slot> _gone = <_Slot>[];
  int _nextId = 0;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RollingAmount old) {
    super.didUpdateWidget(old);
    if (old.raw != widget.raw) _sync();
    if (old.shakes != widget.shakes && !MediaQuery.disableAnimationsOf(context)) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  /// Typing changes the end of the number, so what still matches from the
  /// front stays and only the rest leaves or arrives.
  void _sync() {
    final bool faint = widget.raw.isEmpty;
    final String want = faint ? '0' : widget.raw;
    int same = 0;
    while (same < _digits.length &&
        same < want.length &&
        _digits[same].char == want[same] &&
        _digits[same].faint == faint) {
      same++;
    }
    _retire(_digits.sublist(same));
    _digits.removeRange(same, _digits.length);
    for (int i = same; i < want.length; i++) {
      _digits.add(_Slot(_nextId++, want[i], faint: faint));
    }

    final int dot = want.indexOf('.');
    final int whole = dot < 0 ? want.length : dot;
    final Set<int> need = <int>{
      for (int n = 3; n < whole; n++)
        if (_commaBefore(n)) n,
    };
    for (final int n in _commas.keys.toList()) {
      if (!need.contains(n)) _retire(<_Slot>[_commas.remove(n)!]);
    }
    for (final int n in need) {
      _commas.putIfAbsent(n, () => _Slot(_nextId++, ','));
    }
  }

  void _retire(List<_Slot> slots) {
    for (final _Slot s in slots) {
      s.leaving = true;
      _gone.add(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool still = MediaQuery.disableAnimationsOf(context);
    final TextStyle style = PhoebeText.hero(t).merge(widget.style);
    final TextPainter p = TextPainter(textDirection: TextDirection.ltr);
    double widthOf(String c) {
      p.text = TextSpan(text: c, style: style);
      p.layout();
      return p.width;
    }

    final double height = (p
          ..text = TextSpan(text: '0', style: style)
          ..layout())
        .height;
    final int dot = _digits.indexWhere((_Slot s) => s.char == '.');
    final int whole = dot < 0 ? _digits.length : dot;
    double x = 0;
    final List<_Slot> live = <_Slot>[];
    for (int i = 0; i < _digits.length; i++) {
      final _Slot? comma = i > 0 && i < whole ? _commas[whole - i] : null;
      if (comma != null) {
        comma.x = x;
        x += widthOf(',');
        live.add(comma);
      }
      _digits[i].x = x;
      x += widthOf(_digits[i].char);
      live.add(_digits[i]);
    }
    p.dispose();
    if (still) _gone.clear();

    final Widget number = AnimatedContainer(
      duration: still ? Duration.zero : _glide,
      curve: Curves.easeOutCubic,
      width: x,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (final _Slot s in <_Slot>[..._gone, ...live])
            AnimatedPositioned(
              key: ValueKey<int>(s.id),
              duration: still ? Duration.zero : _glide,
              curve: Curves.easeOutCubic,
              left: s.x,
              top: 0,
              child: _Glyph(
                char: s.char,
                style: style.copyWith(color: s.faint ? t.textTertiary : null),
                flash: s.faint || s.char == ',' ? null : t.accent,
                leaving: s.leaving,
                still: still,
                onGone: () => setState(() => _gone.remove(s)),
              ),
            ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: _shake,
      builder: (_, Widget? child) => Transform.translate(
        offset: Offset(math.sin(_shake.value * math.pi * 5) * 10 * (1 - _shake.value), 0),
        child: child,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text('₹', style: style.copyWith(fontSize: style.fontSize! * 0.6, color: t.textSecondary)),
          const SizedBox(width: 2),
          number,
        ],
      ),
    );
  }
}

class _Glyph extends StatefulWidget {
  const _Glyph({
    required this.char,
    required this.style,
    required this.flash,
    required this.leaving,
    required this.still,
    required this.onGone,
  });
  final String char;
  final TextStyle style;

  /// The colour a new digit arrives in.
  final Color? flash;
  final bool leaving;
  final bool still;
  final VoidCallback onGone;

  @override
  State<_Glyph> createState() => _GlyphState();
}

class _GlyphState extends State<_Glyph> with TickerProviderStateMixin {
  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: widget.still ? 1 : 0);
  late final AnimationController _out = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))
    ..addStatusListener((AnimationStatus s) {
      if (s == AnimationStatus.completed) widget.onGone();
    });

  @override
  void initState() {
    super.initState();
    if (!widget.still) _in.forward();
  }

  @override
  void didUpdateWidget(_Glyph old) {
    super.didUpdateWidget(old);
    if (widget.leaving && !old.leaving) _out.forward();
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_in, _out]),
      builder: (_, _) {
        final double a = const Interval(0, 0.65, curve: Curves.easeOutBack).transform(_in.value);
        final double seen = const Interval(0, 0.3).transform(_in.value);
        final double colour = const Interval(0.35, 1, curve: Curves.easeOut).transform(_in.value);
        final double o = Curves.easeIn.transform(_out.value);
        final double size = widget.style.fontSize ?? 40;
        return Opacity(
          opacity: (seen * (1 - o)).clamp(0, 1),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.translationValues(size * 0.15 * o, size * (0.45 * (1 - a) + 0.6 * o), 0)
              ..rotateZ(0.5 * o)
              ..scaleByDouble(0.5 + 0.5 * a, 0.5 + 0.5 * a, 1, 1),
            child: Text(
              widget.char,
              style: widget.style.copyWith(
                color: widget.flash == null ? null : Color.lerp(widget.flash, widget.style.color, colour),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// [HeroAmount] that rolls from its old figure to the new one, so an added
/// expense is seen to count. The first figure appears as it is.
class CountingHero extends StatelessWidget {
  const CountingHero(this.paise, {super.key});
  final int paise;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: paise.toDouble(), end: paise.toDouble()),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, double v, _) => HeroAmount(v.round()),
      );
}
