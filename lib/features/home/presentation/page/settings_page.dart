import 'package:edunest_app/core/cubits/theme_cubit.dart';
import 'package:edunest_app/core/theme/app_colors.dart';
import 'package:edunest_app/core/theme/app_text_styles.dart';
import 'package:edunest_app/features/faq/presentation/pages/faq_page.dart';
import 'package:edunest_app/features/security_privacy/presentation/pages/security_privacy_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _openPage(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        final isDark = themeMode == ThemeMode.dark;
        final foregroundColor = isDark
            ? AppColors.darkTextPrimary
            : AppColors.textPrimary;
        final secondaryColor = isDark
            ? AppColors.darkTextSecondary
            : AppColors.textSecondary;

        return Scaffold(
          backgroundColor: isDark
              ? AppColors.darkBackground
              : AppColors.background,
          appBar: AppBar(
            title: const Text('Settings'),
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
            foregroundColor: foregroundColor,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Make EduNest yours',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: foregroundColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Manage how the app looks and your account preferences.',
                style: AppTextStyles.bodyMedium.copyWith(color: secondaryColor),
              ),
              const SizedBox(height: 28),
              _SettingsSection(
                title: 'APPEARANCE',
                isDark: isDark,
                child: _SettingsRow(
                  icon: isDark ? Iconsax.moon : Iconsax.sun_1,
                  title: 'Dark mode',
                  subtitle: 'Use a darker color theme',
                  isDark: isDark,
                  trailing: Switch.adaptive(
                    value: isDark,
                    activeThumbColor: AppColors.darkPrimary,
                    activeTrackColor: AppColors.darkPrimary.withValues(
                      alpha: 0.4,
                    ),
                    onChanged: (enabled) async {
                      try {
                        await context.read<ThemeCubit>().setDarkMode(enabled);
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not change theme: $error'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SettingsSection(
                title: 'PRIVACY & SECURITY',
                isDark: isDark,
                child: _SettingsRow(
                  icon: Iconsax.security,
                  title: 'Security & Privacy',
                  subtitle: 'Manage your account and privacy options',
                  isDark: isDark,
                  onTap: () => _openPage(context, const SecurityPrivacyPage()),
                ),
              ),
              const SizedBox(height: 20),
              _SettingsSection(
                title: 'HELP & SUPPORT',
                isDark: isDark,
                child: _SettingsRow(
                  icon: Iconsax.message_question,
                  title: 'Terms & FAQ',
                  subtitle: 'Find answers and get support',
                  isDark: isDark,
                  onTap: () => _openPage(context, const FaqPage()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.isDark,
    required this.child,
  });

  final String title;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkDivider : AppColors.divider,
            ),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkPrimary : AppColors.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: secondaryColor,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
