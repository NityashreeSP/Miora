import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../core/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user ?? {};
    final isDark = app.themeMode == ThemeMode.dark;

    final bg = isDark ? AppColors.charcoal : AppColors.ivory;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final ink = isDark ? AppColors.inkDark : AppColors.ink;
    final muted = isDark ? AppColors.mutedInkDark : AppColors.mutedInk;
    final accent = isDark ? AppColors.peachDark : AppColors.sage;
    final heroPhoto = (user['homeHeroPhoto'] ?? '').toString();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
              children: [
                Text(
                  'Profile & Settings',
                  style: GoogleFonts.fraunces(
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Personalize your life space',
                  style: GoogleFonts.manrope(
                    fontSize: 13.5,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 22),

                // User Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: accent, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 34,
                          backgroundColor: isDark ? AppColors.surfaceAltDark : AppColors.peach,
                          backgroundImage: heroPhoto.isNotEmpty ? NetworkImage(heroPhoto) : null,
                          child: heroPhoto.isEmpty
                              ? Icon(Icons.person_outline_rounded, size: 32, color: ink)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (user['name'] ?? 'My Space').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.fraunces(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                            if ((user['email'] ?? '').toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                user['email'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Appearance Section
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'APPEARANCE',
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: muted,
                    ),
                  ),
                ),
                Material(
                  color: cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    activeThumbColor: accent,
                    secondary: CircleAvatar(
                      backgroundColor: accent.withValues(alpha: isDark ? 0.2 : 0.14),
                      child: Icon(
                        isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Dark Mode',
                      style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w700, color: ink),
                    ),
                    subtitle: Text(
                      isDark ? 'Charcoal, muted peach & sage' : 'Warm ivory, sage & terracotta',
                      style: GoogleFonts.manrope(fontSize: 12.5, color: muted),
                    ),
                    value: isDark,
                    onChanged: (_) => app.toggleTheme(),
                  ),
                ),
                const SizedBox(height: 22),

                // Account Section
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'ACCOUNT',
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: muted,
                    ),
                  ),
                ),
                Material(
                  color: cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    leading: CircleAvatar(
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.14),
                      child: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                    ),
                    title: Text(
                      'Sign Out',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.redAccent,
                      ),
                    ),
                    subtitle: Text(
                      'Log out of your account on this device',
                      style: GoogleFonts.manrope(fontSize: 12.5, color: muted),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Colors.redAccent),
                    onTap: () => app.logout(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

