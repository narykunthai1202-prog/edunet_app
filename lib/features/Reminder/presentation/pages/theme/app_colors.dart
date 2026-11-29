import 'package:flutter/material.dart';
import 'package:edunest_app/core/theme/app_colors.dart' as app;

class AppColors {
  AppColors._();

  static const Color background = app.AppColors.background;
  static const Color todayCircle = app.AppColors.primary;
  static const Color sunday = app.AppColors.error;
  static const Color gridLine = app.AppColors.divider;
  static const Color outsideMonthText = app.AppColors.textMuted;

  static const List<Color> todoPalette = [
    app.AppColors.navyBlue,
    app.AppColors.primaryLight,
    app.AppColors.info,
    app.AppColors.warning,
    app.AppColors.error,
  ];
}

/// Alias so `todoColorPalette` can be accessed directly without `AppColors.`
const List<Color> todoColorPalette = AppColors.todoPalette;
