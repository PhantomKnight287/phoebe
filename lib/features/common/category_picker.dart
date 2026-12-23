import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../providers.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/rows.dart';
import '../categories/category_form_screen.dart';

/// What the user picked. A null [id] is an explicit "None".
class CategoryChoice {
  const CategoryChoice(this.id);
  final int? id;
}

const int _none = -1;
const int _new = -2;

/// The category sheet, with "New category…". Null if dismissed. [allowNone]
/// adds "None" for places where no category is a valid answer.
Future<CategoryChoice?> pickCategory(
  BuildContext context,
  WidgetRef ref, {
  int? selected,
  bool allowNone = false,
}) async {
  final PhoebeTokens t = context.tokens;
  final List<Category> cats = await ref.read(categoriesRepositoryProvider).all();
  if (!context.mounted) return null;
  final int? picked = await showPicker<int>(
    context,
    title: 'Category',
    selected: selected ?? (allowNone ? _none : null),
    options: <PickerOption<int>>[
      if (allowNone) const PickerOption<int>(value: _none, label: 'None'),
      const PickerOption<int>(value: _new, label: 'New category…'),
      for (final Category c in cats)
        PickerOption<int>(
          value: c.id,
          label: c.name,
          leading: CategoryIconButton(icon: categoryIcon(c.icon), color: t.category(c.colorToken), size: 36),
        ),
    ],
  );
  if (picked == null) return null;
  if (picked == _none) return const CategoryChoice(null);
  if (picked != _new) return CategoryChoice(picked);
  if (!context.mounted) return null;
  final int? made = await Navigator.of(context).push<int>(
    MaterialPageRoute<int>(builder: (_) => const CategoryFormScreen()),
  );
  return made == null ? null : CategoryChoice(made);
}
