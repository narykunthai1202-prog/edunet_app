import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// A clean, professional background for EduNest (Build Bright University).
class GradientBackground extends StatelessWidget {
  final Widget child;
  final bool showFloatingOrbs;

  const GradientBackground({
    super.key,
    required this.child,
    this.showFloatingOrbs = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Base subtle background
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBackground : AppColors.white,
            gradient: isDark
                ? const LinearGradient(
                    colors: [AppColors.darkBackground, AppColors.darkSurface],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : const LinearGradient(
                    colors: [
                      AppColors.white,
                      Color(0xFFF7FAFD),
                      AppColors.lightBlue,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
          ),
        ),

        // Optional subtle ambient glow
        if (showFloatingOrbs && !isDark) ...[
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.lightBlue.withValues(alpha: 0.6),
                    AppColors.lightBlue.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 240,
            left: -80,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.lightBlue.withValues(alpha: 0.4),
                    AppColors.lightBlue.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],

        // Content
        child,
      ],
    );
  }
}
