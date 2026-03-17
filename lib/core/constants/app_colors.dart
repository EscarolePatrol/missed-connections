import 'package:flutter/material.dart';

// Palette C — Sage & Rust
// Dusty sage greens with a bold rust-orange pop. Earthy, warm, and visually
// punchy without losing its natural feel.
abstract final class AppColors {
  // Primary palette
  static const darkSage = Color(0xFF2A3828);  // text, nav
  static const sage = Color(0xFF5C7A58);      // icons, friend layer
  static const lichen = Color(0xFFA8C498);    // muted accent, borders
  static const rust = Color(0xFFD45A2A);      // primary CTA, pins, highlights
  static const sand = Color(0xFFC4945A);      // secondary accent, warning
  static const linen = Color(0xFFF4F1EC);     // screen background

  // Semantic aliases used throughout the app
  static const warmBrown = darkSage;        // was warmBrown → now darkSage
  static const coffeeBrown = sage;          // was coffeeBrown → now sage
  static const mutedOrange = sand;          // was mutedOrange → now sand
  static const softYellow = lichen;         // was softYellow → now lichen
  static const terracotta = rust;           // was terracotta → now rust
  static const parchment = linen;           // was parchment → now linen

  // Sticky note colors (keep earthy tones consistent with new palette)
  static const stickyYellow = Color(0xFFFFF0C4);
  static const stickyPeach = Color(0xFFFFDFB2);
  static const stickyPink = Color(0xFFF8C8C0);
  static const stickyMint = Color(0xFFC8DEC4);
  static const stickyLavender = Color(0xFFD1C8E8);

  static const stickyNoteColors = [
    stickyYellow,
    stickyPeach,
    stickyPink,
    stickyMint,
    stickyLavender,
  ];

  // Semantic colors
  static const error = Color(0xFFB85C4E);
  static const success = Color(0xFF5C7A58);   // sage
  static const warning = sand;

  // Text colors — based on darkSage
  static const textPrimary = Color(0xFF2A3828);   // darkSage
  static const textSecondary = Color(0xFF4E6048);  // sage-adjacent
  static const textHint = Color(0xFF8A9E85);       // lichen-adjacent

  // Surface colors — based on linen
  static const surface = Color(0xFFF9F6F1);
  static const surfaceVariant = Color(0xFFEDE9E2);
  static const cardShadow = Color(0x1A2A3828);
}
