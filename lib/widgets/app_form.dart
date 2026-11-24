import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Label + input + optional hint, stacked, matching the reference design's
/// form-field layout.
class AppField extends StatelessWidget {
  final String label;
  final String? hint;
  final Widget child;

  const AppField({super.key, required this.label, this.hint, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        child,
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
        ],
      ],
    );
  }
}

/// [InputDecoration] matching the reference design's rounded, filled
/// text-field style. Use directly on existing `TextField`/`TextFormField`
/// widgets during screen migration.
InputDecoration appFieldDecoration({String? placeholder}) {
  return InputDecoration(
    hintText: placeholder,
    hintStyle: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground),
    filled: true,
    fillColor: AppColors.secondary,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      borderSide: BorderSide(color: AppColors.brand, width: 1.5),
    ),
  );
}

class AppTextField extends StatelessWidget {
  final String? placeholder;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextEditingController? controller;

  const AppTextField({
    super.key,
    this.placeholder,
    this.obscureText = false,
    this.keyboardType,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: AppTheme.sans(fontSize: 14),
      decoration: appFieldDecoration(placeholder: placeholder),
    );
  }
}
