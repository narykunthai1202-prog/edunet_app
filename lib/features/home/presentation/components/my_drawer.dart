import 'package:edunest_app/core/theme/app_colors.dart';
import 'package:edunest_app/core/theme/app_text_styles.dart';
import 'package:edunest_app/features/auth/presentation/cubits/auth_cabit.dart';
import 'package:edunest_app/features/archive/presentation/pages/archive_page.dart';
import 'package:edunest_app/features/home/presentation/components/my_drawer_tile.dart';
import 'package:edunest_app/features/home/presentation/page/settings_page.dart';
import 'package:edunest_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:edunest_app/features/post/presentation/pages/post_detail_page.dart';
import 'package:edunest_app/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:edunest_app/features/profile/presentation/pages/edit_profil_page.dart';
import 'package:edunest_app/features/profile/presentation/pages/saved_resource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';

class MyDrawer extends StatelessWidget {
  const MyDrawer({super.key});

  Future<void> _openPage(BuildContext context, Widget page) async {
    Navigator.of(context).pop();
    await Future.delayed(const Duration(milliseconds: 200));

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          final theme = Theme.of(context);
          final isSettingsPage = page is ArchivePage;

          if (!isSettingsPage || theme.brightness == Brightness.dark) {
            return page;
          }

          return Theme(
            data: theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                inversePrimary: Colors.black,
                secondary: Colors.black,
              ),
              textTheme: theme.textTheme.apply(
                bodyColor: Colors.black,
                displayColor: Colors.black,
              ),
            ),
            child: page,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
      elevation: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Brand Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? AppColors.darkCardGradient
                      : AppColors.cardGradient,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDark ? AppColors.darkDivider : AppColors.divider,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.school_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EduNest',
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Build Bright, Cambodia',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'NAVIGATION',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(height: 6),

              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    MyDrawerTile(
                      icon: Iconsax.edit,
                      title: 'Edit Profile',
                      onTap: () {
                        Navigator.of(context).pop();
                        final currentuser = context
                            .read<ProfileCubit>()
                            .currentUser;
                        if (currentuser != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  EditProfilePage(user: currentuser),
                            ),
                          );
                        }
                      },
                    ),
                    MyDrawerTile(
                      icon: Iconsax.bookmark,
                      title: 'Saved Resources',
                      onTap: () async {
                        Navigator.of(context).pop();
                        await Future.delayed(const Duration(milliseconds: 200));
                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SavedResource(
                              onTap: (post) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        PostDetailPage(postId: post.id),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                    MyDrawerTile(
                      icon: Iconsax.archive,
                      title: 'Archive & Trash',
                      onTap: () => _openPage(context, const ArchivePage()),
                    ),
                    MyDrawerTile(
                      icon: Iconsax.info_circle,
                      title: 'Welcome Tour',
                      onTap: () =>
                          _openPage(context, OnboardingPage(onFinish: () {})),
                    ),
                    MyDrawerTile(
                      icon: Iconsax.setting_2,
                      title: 'Settings',
                      onTap: () => _openPage(context, const SettingsPage()),
                    ),
                  ],
                ),
              ),

              Divider(
                color: isDark ? AppColors.darkDivider : AppColors.divider,
                height: 16,
              ),

              MyDrawerTile(
                icon: Iconsax.logout,
                title: 'Log Out',
                isDestructive: true,
                onTap: () => context.read<AuthCubit>().logout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
