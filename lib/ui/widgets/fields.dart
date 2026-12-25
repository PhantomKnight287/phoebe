import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Single-line text input in the app's inset style.
class PhoebeTextField extends StatelessWidget {
  const PhoebeTextField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.keyboardType,
    this.onChanged,
    this.maxLength,
    this.autofocus = false,
    this.prefixText,
    this.textInputAction,
    this.onSubmitted,
    this.obscure = false,
  });

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final bool autofocus;
  final String? prefixText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// A password: hidden, and kept away from the keyboard's memory.
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dim.radiusInput),
      borderSide: BorderSide(color: t.edge),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(label!, style: PhoebeText.label(t)),
          const SizedBox(height: 6),
        ],
        TextField(
          obscureText: obscure,
          autocorrect: !obscure,
          enableSuggestions: !obscure,
          controller: controller,
          autofocus: autofocus,
          keyboardType: keyboardType,
          maxLength: maxLength,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: textInputAction,
          cursorColor: t.accent,
          style: PhoebeText.body(t),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: PhoebeText.body(t).copyWith(color: t.textTertiary),
            prefixText: prefixText,
            prefixStyle: PhoebeText.body(t).copyWith(color: t.textSecondary),
            counterText: '',
            filled: true,
            fillColor: t.surfaceInset,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(borderSide: BorderSide(color: t.accent)),
          ),
        ),
      ],
    );
  }
}
