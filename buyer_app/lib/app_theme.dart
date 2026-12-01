import 'package:flutter/material.dart' hide Text;
import 'package:google_fonts/google_fonts.dart';

// JewelDhan colours: black and gold. Same colours as the seller website. Dark mode follows the phone's setting.
class Brand {
  static const brand = Color(0xFFB07D24); // gold on light screens
  static const brandDarkMode = Color(
    0xFFD9AA48,
  ); // brighter gold on black screens
  static const onBrand = Color(0xFF14100A); // dark text on gold buttons
  static const rose = Color(0xFFF0B7A4);
}

Color okColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFF3CCF87)
    : const Color(0xFF14804A);
Color warnColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFFF0A24B)
    : const Color(0xFFB45309);
Color badColor(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xFFFF7A6E)
    : const Color(0xFFC0281D);
Color mutedColor(BuildContext c) => Theme.of(c).colorScheme.onSurfaceVariant;
Color lineColor(BuildContext c) => Theme.of(c).colorScheme.outlineVariant;

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Brand.brand,
        brightness: brightness,
      ).copyWith(
        primary: dark ? Brand.brandDarkMode : Brand.brand,
        onPrimary: Brand.onBrand,
        surface: dark ? const Color(0xFF101016) : Colors.white,
        onSurface: dark ? const Color(0xFFF1EAD6) : const Color(0xFF14120C),
        onSurfaceVariant: dark
            ? const Color(0xFFA59F8A)
            : const Color(0xFF6B665A),
        outlineVariant: dark
            ? const Color(0xFF2A2518)
            : const Color(0xFFE9E2D0),
        surfaceTint: Colors.transparent,
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
  );
  return base.copyWith(
    scaffoldBackgroundColor: dark
        ? const Color(0xFF07070B)
        : const Color(0xFFFAF7F0),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
  );
}
