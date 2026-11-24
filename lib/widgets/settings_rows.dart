import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Grouped settings section (uppercase label + bordered card of rows) —
/// used on Paramètres/Profil/Admin screens.
class SettingsSection extends StatelessWidget {
  final String title;
  final Widget child;
  const SettingsSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppTheme.sans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedForeground,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ],
      ),
    );
  }
}

class SettingsRowShell extends StatelessWidget {
  final Widget child;
  final bool last;
  const SettingsRowShell({super.key, required this.child, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: child,
    );
  }
}

class SelectRow extends StatelessWidget {
  final String label;
  final String value;
  final bool last;
  final VoidCallback? onTap;
  const SelectRow({super.key, required this.label, required this.value, this.last = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final row = SettingsRowShell(
      last: last,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500)),
          Text(value, style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground)),
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

class ToggleRowItem extends StatelessWidget {
  final String label;
  final String sub;
  final bool on;
  final ValueChanged<bool> onChanged;
  final bool last;
  const ToggleRowItem({
    super.key,
    required this.label,
    required this.sub,
    required this.on,
    required this.onChanged,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsRowShell(
      last: last,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                ],
              ],
            ),
          ),
          Switch(
            value: on,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.mutedForeground.withValues(alpha: 0.3),
            inactiveThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class LinkRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final bool last;
  final VoidCallback? onTap;
  const LinkRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.last = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SettingsRowShell(
        last: last,
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.mutedForeground),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500))),
            if (value != null) ...[
              Text(value!, style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground)),
              const SizedBox(width: 6),
            ],
            Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}

/// Menu-list row used on Profile/Admin home screens (icon tile + label +
/// sub + chevron/badge).
class MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final bool last;
  final VoidCallback? onTap;
  final int? badge;

  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.sub,
    this.last = false,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SettingsRowShell(
        last: last,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: AppColors.foreground),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(sub, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (badge != null && badge! > 0)
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
                child: Text('$badge', style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.brandForeground)),
              )
            else
              Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}

/// Segmented pill-choice control used for priority/weather/access-level
/// pickers.
class ChoiceChips<T> extends StatelessWidget {
  final List<T> options;
  final T value;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final IconData Function(T)? iconOf;

  const ChoiceChips({
    super.key,
    required this.options,
    required this.value,
    required this.labelOf,
    required this.onChanged,
    this.iconOf,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: options.map((o) {
        final active = o == value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: o == options.last ? 0 : 8),
            child: GestureDetector(
              onTap: () => onChanged(o),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: iconOf != null ? 14 : 10),
                decoration: BoxDecoration(
                  color: active ? AppColors.brandMuted : AppColors.secondary,
                  border: Border.all(color: active ? AppColors.brand : AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (iconOf != null) ...[
                      Icon(iconOf!(o), size: 22, color: active ? AppColors.brand : AppColors.mutedForeground),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      labelOf(o),
                      style: AppTheme.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: active ? AppColors.brand : AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
