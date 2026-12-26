import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import 'category_form_screen.dart';

/// Every category, built-in and custom. Tap to edit; add new ones below.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    void open(Category? c) => Navigator.of(context).push(
          MaterialPageRoute<int>(builder: (_) => CategoryFormScreen(existing: c)),
        );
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
                Expanded(child: Text('Categories', style: PhoebeText.title(t))),
                Semantics(
                  button: true,
                  label: 'Add category',
                  child: RaisedSurface(
                    radius: 24,
                    width: Dim.minTouch,
                    height: Dim.minTouch,
                    haptic: HapticKind.selection,
                    onTap: () => open(null),
                    child: Center(child: Icon(LucideIcons.plus, size: 20, color: t.textPrimary)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RaisedCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final Category c in cats)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => Haptics.light(),
                      onTap: () => open(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: <Widget>[
                            CategoryIconButton(icon: categoryIcon(c.icon), color: t.category(c.colorToken), size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(c.name, style: PhoebeText.body(t)),
                                  if (c.description.isNotEmpty)
                                    Text(c.description, style: PhoebeText.caption(t)),
                                  if (!c.countsAsSpend)
                                    Text('Not counted as spending', style: PhoebeText.caption(t)),
                                ],
                              ),
                            ),
                            Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
