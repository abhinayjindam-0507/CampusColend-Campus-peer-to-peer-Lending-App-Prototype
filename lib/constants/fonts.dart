import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'palette.dart';

class AppFonts {
  // Option A Upgraded Pairing: Bricolage Grotesque + DM Sans + Space Mono
  static TextStyle brandDisplay({
    double size = 36,
    Color color = AppPalette.textPrimary,
    double letterSpacing = -0.5,
    FontWeight weight = FontWeight.w800,
  }) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color,
        height: 1.05,
      );

  static TextStyle cardTitle({
    double size = 15,
    Color color = AppPalette.textPrimary,
    FontWeight weight = FontWeight.w700,
  }) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.3,
        color: color,
      );

  static TextStyle heading({
    double size = 20,
    Color color = AppPalette.textPrimary,
    FontWeight weight = FontWeight.w700,
  }) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle body({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color color = AppPalette.textSecondary,
    double height = 1.3,
  }) =>
      GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle monoBadge({
    double size = 11,
    Color color = AppPalette.emeraldDark,
    FontWeight weight = FontWeight.w700,
  }) =>
      GoogleFonts.spaceMono(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.2,
        color: color,
      );
}
