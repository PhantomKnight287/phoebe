import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Screen title row with optional trailing widgets.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing = const <Widget>[]});
  final String title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: PhoebeText.title(t).copyWith(fontSize: 22)),
            ),
          ),
          for (final Widget w in trailing) ...<Widget>[const SizedBox(width: 10), w],
        ],
      ),
    );
  }
}
