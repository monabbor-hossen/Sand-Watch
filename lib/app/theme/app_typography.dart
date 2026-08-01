import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography tokens built on Manrope (primary) via google_fonts.
///
/// Apply via [AppTypography.textTheme] in [AppTheme].
abstract final class AppTypography {
  static TextTheme textTheme(TextTheme base) {
    final manrope = GoogleFonts.manropeTextTheme(base);
    return manrope;
  }
}
