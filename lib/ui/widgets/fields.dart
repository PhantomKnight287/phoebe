import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../showcase.dart';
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
    this.leading,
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
        leading = null,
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

  /// Beside the input, under the label.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dim.radiusInput),
      borderSide: BorderSide(color: t.edge),
    );
    final Widget input = _MaskedInShowcase(
      active: money,
      controller: controller,
      field: (ValueChanged<String> typed) => TextField(
      obscureText: obscure,
      autocorrect: !obscure,
      enableSuggestions: !obscure,
      controller: controller,
      inputFormatters: money ? <TextInputFormatter>[MoneyInputFormatter()] : null,
      autofocus: autofocus,
      keyboardType: keyboardType,
      maxLength: maxLength,
      onChanged: (String s) {
        typed(s);
        onChanged?.call(s);
      },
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
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(label!, style: PhoebeText.label(t)),
          const SizedBox(height: 6),
        ],
        if (leading == null)
          input
        else
          Row(children: <Widget>[leading!, const SizedBox(width: 10), Expanded(child: input)]),
        if (help != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(help!, style: PhoebeText.caption(t)),
        ],
      ],
    );
  }
}

/// In showcase mode an amount that was already in the field is drawn as dots
/// and cannot be edited. The [controller] keeps it, so saving changes nothing.
/// What the user types there themselves can be seen.
class _MaskedInShowcase extends StatefulWidget {
  const _MaskedInShowcase({required this.active, required this.controller, required this.field});
  final bool active;
  final TextEditingController controller;
  final Widget Function(ValueChanged<String> typed) field;

  @override
  State<_MaskedInShowcase> createState() => _MaskedInShowcaseState();
}

class _MaskedInShowcaseState extends State<_MaskedInShowcase> {
  bool _typed = false;

  @override
  Widget build(BuildContext context) {
    final Widget field = widget.field((_) => _typed = true);
    if (!widget.active || !Showcase.on.value) return field;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (BuildContext context, TextEditingValue v, _) {
        if (v.text.isEmpty || _typed) return field;
        final PhoebeTokens t = context.tokens;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: t.surfaceInset,
            borderRadius: BorderRadius.circular(Dim.radiusInput),
            border: Border.all(color: t.edge),
          ),
          child: Text(maskedAmount, style: PhoebeText.body(t)),
        );
      },
    );
  }
}
