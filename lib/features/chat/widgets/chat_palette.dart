import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class ChatPalette {
  final Color canvas;
  final Color surface;
  final Color rose;
  final Color mauve;
  final Color plum;
  final Color ink;
  final Color muted;
  final Color border;
  final Color unreadSurface;
  final Color onSelected;
  final LinearGradient headerGradient;

  const ChatPalette._({
    required this.canvas,
    required this.surface,
    required this.rose,
    required this.mauve,
    required this.plum,
    required this.ink,
    required this.muted,
    required this.border,
    required this.unreadSurface,
    required this.onSelected,
    required this.headerGradient,
  });

  factory ChatPalette.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isDark) {
      return const ChatPalette._(
        canvas: AppColors.darkBackground,
        surface: AppColors.darkCard,
        rose: AppColors.darkPrimary,
        mauve: AppColors.darkPrimaryLight,
        plum: AppColors.darkPrimary,
        ink: AppColors.darkTextPrimary,
        muted: AppColors.darkTextSecondary,
        border: AppColors.darkDivider,
        unreadSurface: Color(0xFF1A3B63),
        onSelected: Colors.white,
        headerGradient: LinearGradient(
          colors: [Color(0xFF0F243E), Color(0xFF163254)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    }

    return const ChatPalette._(
      canvas: AppColors.white,
      surface: AppColors.lightBlue,
      rose: AppColors.navyBlue,
      mauve: Color(0xFF2A5994),
      plum: AppColors.navyBlue,
      ink: AppColors.darkSlate,
      muted: AppColors.textSecondary,
      border: AppColors.divider,
      unreadSurface: Color(0xFFD6E4F0),
      onSelected: Colors.white,
      headerGradient: LinearGradient(
        colors: [Color(0xFF153D70), Color(0xFF1E5194)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }
}
