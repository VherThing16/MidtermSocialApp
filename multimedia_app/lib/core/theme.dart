import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Cosmic blue color palette
  static const Color primaryColor = Color(0xFF1e3a5f); // Dark navy blue
  static const Color secondaryColor = Color(0xFF2c5282); // Medium blue
  static const Color accentColor = Color(0xFF4299e1); // Light blue
  static const Color surfaceColor = Color(0xFF63b3ed); // Very light blue
  static const Color backgroundColor = Color(
    0xFF0a0e27,
  ); // Very dark blue (cosmic)
  static const Color lightBackgroundColor = Color(
    0xFFF0F2F5,
  ); // Light gray background
  static const Color lightSurfaceColor = Color(
    0xFFFFFFFF,
  ); // White surface for light mode (cards, app bar)
  static const Color errorColor = Color(0xFFe53e3e);
  static const Color successColor = Color(0xFF38a169);
  static const Color warningColor = Color(0xFFd69e2e);

  // Cosmic theme colors
  static const Color cardBackground = Color(0xFF1e3a5f);
  static const Color textPrimary = Color(0xFFe2e8f0);
  static const Color lightTextPrimary = Color(
    0xFF2c3e50,
  ); // Dark color for primary text in light mode
  static const Color textSecondary = Color(0xFF94a3b8);
  static const Color lightTextSecondary = Color(
    0xFF34495e,
  ); // Dark color for secondary text in light mode

  // Dark mode text colors - better contrast
  static const Color darkTextPrimary = Color(
    0xFFE3F2FD,
  ); // Light blue for primary text in dark mode
  static const Color darkTextSecondary = Color(
    0xFF93C5FD,
  ); // Lighter blue for secondary text in dark mode
  static const Color dividerColor = Color(0xFF334155);
  static const Color lightDividerColor = Color(0xFFE0E0E0); // Light divider
  static const Color shadowColor = Color(0x1A000000);

  // Username colors - light and adaptive
  static const Color lightUsernameColor = Color(
    0xFF1976D2,
  ); // Blue for light mode
  static const Color darkUsernameColor = Color(
    0xFF63b3ed,
  ); // Light blue for dark mode

  // Typography - Poppins fonts (Pinterest style)
  static TextStyle get headingStyle => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );

  static TextStyle get appBarTitleStyle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get lightHeadingStyle => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: lightTextPrimary, // Dark blue for titles
  );

  static TextStyle get lightAppBarTitleStyle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: lightTextPrimary,
  );

  static TextStyle get subtitleStyle => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get lightSubtitleStyle => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: lightTextPrimary, // Dark blue for subtitles
  );

  static TextStyle get bodyStyle => GoogleFonts.poppins(
    fontSize: 16,
    color: textPrimary,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get lightBodyStyle => GoogleFonts.poppins(
    fontSize: 16,
    color: lightTextPrimary,
    fontWeight: FontWeight.w400,
  ); // Dark color for body text

  static TextStyle get captionStyle => GoogleFonts.poppins(
    fontSize: 14,
    color: textSecondary,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get lightCaptionStyle => GoogleFonts.poppins(
    fontSize: 14,
    color: lightTextSecondary,
    fontWeight: FontWeight.w400,
  ); // Sky blue for captions

  static TextStyle get subheadingStyle => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get lightSubheadingStyle => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: lightTextSecondary, // Sky blue for subheadings
  );

  // Cosmic-inspired theme data
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primarySwatch: Colors.blue,
      scaffoldBackgroundColor: lightBackgroundColor,
      cardColor: lightSurfaceColor,

      // Text theme for light mode
      textTheme: TextTheme(
        displayLarge: lightHeadingStyle,
        headlineMedium: lightHeadingStyle,
        headlineSmall: lightSubheadingStyle,
        titleLarge: lightSubtitleStyle,
        titleMedium: lightSubheadingStyle,
        bodyLarge: lightBodyStyle,
        bodyMedium: lightBodyStyle,
        bodySmall: lightCaptionStyle,
        labelSmall: lightCaptionStyle,
        displaySmall: lightCaptionStyle,
      ),

      // Set default font family for all text
      fontFamily: 'Poppins',

      appBarTheme: AppBarTheme(
        backgroundColor: lightSurfaceColor,
        elevation: 0,
        titleTextStyle: lightAppBarTitleStyle,
        iconTheme: IconThemeData(color: lightTextPrimary),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightTextPrimary, // Dark text color for buttons
          foregroundColor: Colors.white, // White text on buttons
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),

      cardTheme: const CardThemeData(
        color: lightSurfaceColor,
        elevation: 2,
        shadowColor: shadowColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightSurfaceColor,
        selectedItemColor: lightTextPrimary,
        unselectedItemColor: lightTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primarySwatch: Colors.blue,
      scaffoldBackgroundColor: backgroundColor,
      cardColor: cardBackground,

      // Text theme for dark mode
      textTheme: TextTheme(
        displayLarge: GoogleFonts.poppins(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: darkTextPrimary, // White for titles
        ),
        headlineMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary, // White for titles
        ),
        headlineSmall: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary, // White for titles
        ),
        titleLarge: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: darkTextSecondary, // Light blue for subtitles
        ),
        titleMedium: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: darkTextSecondary, // Light blue for subtitles
        ),
        bodyLarge: GoogleFonts.poppins(
          fontSize: 16,
          color: darkTextPrimary, // White for body text
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: GoogleFonts.poppins(
          fontSize: 16,
          color: darkTextPrimary, // White for body text
          fontWeight: FontWeight.w400,
        ),
        bodySmall: GoogleFonts.poppins(
          fontSize: 14,
          color: darkTextSecondary, // Light blue for captions
          fontWeight: FontWeight.w400,
        ),
        labelSmall: GoogleFonts.poppins(
          fontSize: 14,
          color: darkTextSecondary, // Light blue for captions
          fontWeight: FontWeight.w400,
        ),
        displaySmall: GoogleFonts.poppins(
          fontSize: 14,
          color: darkTextSecondary, // Light blue for captions
          fontWeight: FontWeight.w400,
        ),
      ),

      // Set default font family for all text
      fontFamily: 'Poppins',

      appBarTheme: AppBarTheme(
        backgroundColor: backgroundColor,
        elevation: 0,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary, // White for app bar title in dark mode
        ),
        iconTheme: IconThemeData(
          color: darkTextPrimary,
        ), // White icons in dark mode
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),

      cardTheme: const CardThemeData(
        color: cardBackground,
        elevation: 2,
        shadowColor: shadowColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: cardBackground,
        selectedItemColor: accentColor,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }
}
