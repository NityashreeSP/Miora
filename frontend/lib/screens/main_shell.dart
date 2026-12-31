import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/app_theme.dart';
import 'home_screen.dart';
import 'plan_screen.dart';
import 'finance_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  void _setTab(int i) => setState(() => _index = i);

  static const _navItems = [
    (icon: Icons.wb_sunny_outlined, active: Icons.wb_sunny_rounded, label: 'Today'),
    (icon: Icons.calendar_today_outlined, active: Icons.calendar_today_rounded, label: 'Calendar'),
    (icon: Icons.account_balance_wallet_outlined, active: Icons.account_balance_wallet_rounded, label: 'Finances'),
    (icon: Icons.menu_book_outlined, active: Icons.menu_book_rounded, label: 'Journal'),
    (icon: Icons.settings_outlined, active: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.charcoal : AppColors.ivory;
    final surfaceColor = isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final activeBg = isDark ? AppColors.peachDark : AppColors.sageSoft;
    final activeFg = isDark ? AppColors.charcoal : AppColors.sage;
    final inactiveFg = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;
    final titleFg = isDark ? AppColors.inkDark : AppColors.ink;

    final screens = [
      HomeScreen(onNavigateTab: _setTab),
      const PlanScreen(),
      const FinanceScreen(),
      const JournalScreen(),
      const ProfileScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: bgColor,
            body: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 230,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '2027',
                                style: GoogleFonts.fraunces(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w600,
                                  height: 1.0,
                                  color: titleFg,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'LIFE SPACE',
                                style: GoogleFonts.manrope(
                                  fontSize: 10.5,
                                  letterSpacing: 2.2,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppColors.sageDark : AppColors.sage,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        ...List.generate(_navItems.length, (i) {
                          final item = _navItems[i];
                          final selected = _index == i;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _setTab(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: selected ? activeBg : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      selected ? item.active : item.icon,
                                      size: 19,
                                      color: selected ? activeFg : inactiveFg,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.manrope(
                                          fontSize: 13.5,
                                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                          color: selected ? activeFg : inactiveFg,
                                        ),
                                      ),
                                    ),
                                    if (selected)
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: activeFg,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const Spacer(),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.surfaceDark : AppColors.surfaceAltLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.spa_outlined,
                                size: 18,
                                color: isDark ? AppColors.sageDark : AppColors.sage,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Focus & reflect',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: inactiveFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: IndexedStack(index: _index, children: screens),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Mobile Layout: Crisp rounded bottom navigation bar matching reference
        return Scaffold(
          backgroundColor: bgColor,
          body: IndexedStack(index: _index, children: screens),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(top: BorderSide(color: borderColor, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _setTab,
                height: 68,
                backgroundColor: surfaceColor,
                elevation: 0,
                indicatorColor: activeBg,
                destinations: _navItems
                    .map((item) => NavigationDestination(
                          icon: Icon(item.icon, color: inactiveFg),
                          selectedIcon: Icon(item.active, color: activeFg),
                          label: item.label,
                        ))
                    .toList(),
              ),
            ),
          ),
        );
      },
    );
  }
}
