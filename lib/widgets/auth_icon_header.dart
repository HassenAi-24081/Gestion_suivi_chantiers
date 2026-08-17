import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Icon badge + title + subtitle header used on auth screens (login,
/// signup, forgot/reset password, verify code).
class AuthIconHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? subtitleWidget;

  const AuthIconHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitleWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: AppColors.brandMuted, borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, size: 24, color: AppColors.brand),
        ),
        const SizedBox(height: 16),
        Text(title, style: AppTheme.display(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        subtitleWidget ?? Text(subtitle, style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.4)),
      ],
    );
  }
}
