import 'package:flutter/material.dart';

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
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    if (isDark) {
      return const ChatPalette._(
        canvas: Color(0xFF172331),
        surface: Color(0xFF263747),
        rose: Color(0xFF8FB8E8),
        mauve: Color(0xFF759BC5),
        plum: Color(0xFF153D70),
        ink: Color(0xFFF4F7FB),
        muted: Color(0xFFB0BECC),
        border: Color(0xFF405469),
        unreadSurface: Color(0xFF30475E),
        onSelected: Colors.white,
        headerGradient: LinearGradient(
          colors: [
            Color(0xFF153D70),
            Color(0xFF1E568F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    }

    return const ChatPalette._(
      canvas: Color(0xFFF5F8FC),
      surface: Color(0xFFFFFFFF),
      rose: Color(0xFF153D70),
      mauve: Color(0xFF4779AE),
      plum: Color(0xFF153D70),
      ink: Color(0xFF263747),
      muted: Color(0xFF718096),
      border: Color(0xFFDCE5EF),
      unreadSurface: Color(0xFFEAF2FA),
      onSelected: Colors.white,
      headerGradient: LinearGradient(
        colors: [
          Color(0xFF153D70),
          Color(0xFF2B5F96),
          Color(0xFF4779AE),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }
}