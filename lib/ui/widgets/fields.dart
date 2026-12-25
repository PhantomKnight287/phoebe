import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'money_input.dart';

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
    this.textInputAction,
    this.onSubmitted,
    this.obscure = false,
    this.help,
  }) : money = false;

  /// Rupees: commas appear as they are typed.
  const PhoebeTextField.money({
    super.key,
    required this.controller,
    this.hint = '0',
    this.label,
    this.help,
    this.autofocus = false,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
  })  : money = true,
        keyboardType = const TextInputType.numberWithOptions(decimal: true),
        maxLength = null,
        obscure = false;

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// A password: hidden, and kept away from the keyboard's memory.
  final bool obscure;
  final bool money;

  /// What the field means, in one line under it.
  final String? help;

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
          inputFormatters: money ? <TextInputFormatter>[MoneyInputFormatter()] : null,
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
            // Not `prefixText`, which hides while the field is empty.
            prefixIcon: money
                ? Padding(
                    padding: const EdgeInsets.only(left: 16, right: 6),
                    child: Text('₹', style: PhoebeText.body(t).copyWith(color: t.textSecondary)),
                  )
                : null,
            prefixIconConstraints: const BoxConstraints(),
            counterText: '',
            filled: true,
            fillColor: t.surfaceInset,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(borderSide: BorderSide(color: t.accent)),
          ),
        ),
        if (help != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(help!, style: PhoebeText.caption(t)),
        ],
      ],
    );
  }
}
