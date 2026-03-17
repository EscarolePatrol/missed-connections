import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class StickyNoteCard extends StatelessWidget {
  final String title;
  final String body;
  final String? subtitle;
  final VoidCallback? onTap;
  final int colorSeed;
  final double? width;
  final EdgeInsets padding;

  const StickyNoteCard({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.onTap,
    this.colorSeed = 0,
    this.width,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors
        .stickyNoteColors[colorSeed.abs() % AppColors.stickyNoteColors.length];
    // Slight rotation seeded by colorSeed for natural feel
    final rotation = (Random(colorSeed).nextDouble() - 0.5) * 0.04;

    return GestureDetector(
      onTap: onTap,
      child: Transform.rotate(
        angle: rotation,
        child: Container(
          width: width,
          padding: padding,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 8,
                offset: const Offset(2, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.lora(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: GoogleFonts.lora(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
