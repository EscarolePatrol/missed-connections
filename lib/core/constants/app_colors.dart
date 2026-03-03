import 'package:flutter/material.dart';

abstract final class AppColors {
  // Primary palette - warm "coffee shop" aesthetic
  static const parchment = Color(0xFFF5F0E8);
  static const warmBrown = Color(0xFF5C4033);
  static const coffeeBrown = Color(0xFF8B6F47);
  static const mutedOrange = Color(0xFFD4956A);
  static const softYellow = Color(0xFFF2D98B);
  static const terracotta = Color(0xFFCC6B49);

  // Sticky note colors
  static const stickyYellow = Color(0xFFFFF9C4);
  static const stickyPeach = Color(0xFFFFE0B2);
  static const stickyPink = Color(0xFFF8BBD0);
  static const stickyMint = Color(0xFFC8E6C9);
  static const stickyLavender = Color(0xFFD1C4E9);

  static const stickyNoteColors = [
    stickyYellow,
    stickyPeach,
    stickyPink,
    stickyMint,
    stickyLavender,
  ];

  // Semantic colors
  static const error = Color(0xFFB85C4E);
  static const success = Color(0xFF6B8E6B);
  static const warning = Color(0xFFD4956A);

  // Text colors
  static const textPrimary = Color(0xFF3E2C23);
  static const textSecondary = Color(0xFF6D5D53);
  static const textHint = Color(0xFF9E8E83);

  // Surface colors
  static const surface = Color(0xFFFAF7F2);
  static const surfaceVariant = Color(0xFFF0EBE3);
  static const cardShadow = Color(0x1A5C4033);
}
