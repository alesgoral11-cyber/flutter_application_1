import 'package:flutter/material.dart';

import 'models.dart';

Color statusBgColor(OrderStatus s) {
  switch (s) {
    case OrderStatus.done:
      return const Color(0xFFD1FAE5); // zelená
    case OrderStatus.cancelled:
      return const Color(0xFFFEE2E2); // červená
    case OrderStatus.noShow:
      return const Color(0xFFFEF3C7); // žltá
    case OrderStatus.pending:
    default:
      return const Color(0xFFE0E7FF); // modrá
  }
}

Color statusTextColor(OrderStatus s) {
  switch (s) {
    case OrderStatus.done:
      return const Color(0xFF065F46);
    case OrderStatus.cancelled:
      return const Color(0xFF991B1B);
    case OrderStatus.noShow:
      return const Color(0xFF92400E);
    case OrderStatus.pending:
    default:
      return const Color(0xFF1E40AF);
  }
}

String statusLabel(OrderStatus s) {
  switch (s) {
    case OrderStatus.done:
      return 'Vybavené';
    case OrderStatus.cancelled:
      return 'Zrušené';
    case OrderStatus.noShow:
      return 'Neprišiel';
    case OrderStatus.pending:
    default:
      return 'Čaká';
  }
}


/// Pomocná funkcia – z "#6366F1" na Color
Color parseHexColor(String hex) {
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 6) {
    h = 'FF$h';
  }
  final value = int.tryParse(h, radix: 16) ?? 0xFF6366F1;
  return Color(value);
}

/// Globálny background gradient – univerzálny, moderný
const LinearGradient kBackgroundGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [
    Color(0xFFEEF2FF), // jemná modro-fialová
    Color(0xFFE0F2FE), // svetlá modrá
    Color(0xFFF9FAFB), // takmer biela
  ],
);

/// Hlavný ThemeData pre Rezervo – Marvie / iOS štýl
ThemeData buildRezervoTheme(Color primaryColor) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
  );

  // 1) Vlastný textTheme + fontFamily Roboto
  final customTextTheme = base.textTheme.copyWith(
    headlineLarge: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: Color(0xFF111827),
    ),
    headlineMedium: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: Color(0xFF111827),
    ),
    titleMedium: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: Color(0xFF111827),
    ),
    bodyMedium: const TextStyle(
      fontSize: 14,
      color: Color(0xFF374151),
    ),
    labelLarge: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: Color(0xFF111827),
    ),
  ).apply(
    fontFamily: 'Roboto',
  );

  // 2) Aplikácia theme cez copyWith
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,

    /// Farby
    colorScheme: base.colorScheme.copyWith(
      primary: primaryColor,
      secondary: const Color(0xFFFACC15),
      surface: Colors.white,
      background: const Color(0xFFF9FAFB),
    ),

    /// Texty
    textTheme: customTextTheme,

    /// AppBar
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: Color(0xFF111827),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: Color(0xFF111827),
      ),
      iconTheme: IconThemeData(
        color: Color(0xFF111827),
      ),
    ),

    /// SnackBar
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF111827),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 8,
    ),

    /// Karty (kontajnery v štýle Marvie)
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),

    /// Dialógy (AlertDialog, DatePicker sheet atď.)
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Color(0xFF111827),
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        color: Color(0xFF4B5563),
      ),
    ),

    /// BottomSheet (tvoje spodné modálne akcie)
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
    ),

    /// Inputy (TextField)
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: primaryColor, width: 1.4),
      ),
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF9CA3AF),
      ),
      labelStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF6B7280),
        fontWeight: FontWeight.w500,
      ),
    ),

    /// FilledButton (hlavné tlačidlá)
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    /// FAB (plávajúce tlačidlo +)
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
    ),

    /// Chipy (tie tagy hore - login/register, filtre atď.)
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: const Color(0xFFF3F4FF),
      selectedColor: primaryColor.withOpacity(0.14),
      labelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF374151),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
    ),

    /// Ikony
    iconTheme: base.iconTheme.copyWith(
      color: const Color(0xFF6B7280),
      size: 20,
    ),
  );
}
ThemeData buildRezervoDarkTheme(Color primaryColor) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
  );

  return base.copyWith(
    // ❗ NIE ČIERNA
    scaffoldBackgroundColor: const Color(0xFFF9FAFB),

    colorScheme: base.colorScheme.copyWith(
      primary: primaryColor,
      surface: Colors.white,
      background: const Color(0xFFF9FAFB),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF111827),
      elevation: 0,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),

    textTheme: buildRezervoTheme(primaryColor).textTheme,
    iconTheme: const IconThemeData(color: Color(0xFF6B7280)),
  );
}
