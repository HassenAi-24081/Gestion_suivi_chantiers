import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One tab in [AppBottomNav]. Icon + label only — screen wiring stays in
/// each shell (e.g. `AccueilScreen._NavTab`), which is what filters tabs
/// by role/permission and picks the body/AppBar per tab.
class AppBottomNavItem {
  final IconData icon;
  final String label;
  final int? badge;
  const AppBottomNavItem({required this.icon, required this.label, this.badge});
}

/// Bottom navigation bar restyled to match the reference design: flat
/// background, top hairline border, icon+label column, brand-color active
/// state. Visual replacement for [BottomNavigationBar] — same
/// `currentIndex`/`onTap` contract so it drops into existing shells.
class AppBottomNav extends StatelessWidget {
  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final active = i == currentIndex;
              final color = active ? AppColors.brand : AppColors.mutedForeground;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(item.icon, size: 20, color: color),
                          if (item.badge != null && item.badge! > 0)
                            Positioned(
                              right: -6,
                              top: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                                decoration: BoxDecoration(
                                  color: AppColors.destructive,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${item.badge}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
