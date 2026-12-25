import 'package:material_ui/material_ui.dart';

import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/sheet.dart';

/// Edits a transaction note. Returns the new text (possibly empty, which
/// clears the note), or null if dismissed. Shared by Add and the detail
/// sheet.
Future<String?> showNoteEditor(
  BuildContext context,
  String initial, {
  String title = 'Note',
  String hint = 'What was this for?',
  String saveLabel = 'Save note',
  bool numeric = false,
}) async {
  final TextEditingController c = TextEditingController(text: initial);
  final String? result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SheetScaffold(
        title: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (numeric)
              PhoebeTextField.money(
                controller: c,
                hint: hint,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (String v) => Navigator.of(ctx).pop(v),
              )
            else
              PhoebeTextField(
                controller: c,
                hint: hint,
                autofocus: true,
                maxLength: 140,
                textInputAction: TextInputAction.done,
                onSubmitted: (String v) => Navigator.of(ctx).pop(v),
              ),
            const SizedBox(height: 12),
            PrimaryKey(label: saveLabel, onTap: () => Navigator.of(ctx).pop(c.text)),
          ],
        ),
      ),
    ),
  );
  // Dispose after the sheet's closing animation no longer needs it.
  Future<void>.delayed(const Duration(milliseconds: 400), c.dispose);
  return result;
}
