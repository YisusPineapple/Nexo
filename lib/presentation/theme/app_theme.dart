import 'package:flutter/material.dart';

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

/// Defines the "Warm" visual identity of Nexo.
/// Replaces the generic Material defaults with a terracotta/cream palette
/// that feels human, cozy, and less clinical.
class AppTheme {
  const AppTheme._();

  // Core brand colors
  static const Color _seedColor = Color(0xFFD95D39); // Warm Terracotta
  static const Color _surfaceLight = Color(0xFFFDFBF7); // Creamy off-white
  static const Color _surfaceDark = Color(0xFF201511); // Espresso dark

  // Keep lightweight transitions on mobile and zero-cost instant transitions
  // on desktop (Linux/Windows) to avoid full-screen alpha SaveLayer overhead on
  // older GPUs.
  static const _pageTransitions = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: _InstantPageTransitionsBuilder(),
      TargetPlatform.windows: _InstantPageTransitionsBuilder(),
    },
  );

  static ThemeData lightTheme({bool useSystemFont = false}) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.light,
        surface: _surfaceLight,
        surfaceContainerHighest: const Color(0xFFF0EBE1),
      ),
      fontFamily: useSystemFont ? null : 'Outfit',
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        elevation: 0,
        indicatorShape: StadiumBorder(),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        useIndicator: true,
        indicatorShape: StadiumBorder(),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Colors.transparent,
      ),
    );
  }

  static ThemeData darkTheme({bool useSystemFont = false}) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.dark,
        surface: _surfaceDark,
        surfaceContainerHighest: const Color(0xFF2A1F1A),
      ),
      fontFamily: useSystemFont ? null : 'Outfit',
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        elevation: 0,
        indicatorShape: StadiumBorder(),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        useIndicator: true,
        indicatorShape: StadiumBorder(),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Colors.transparent,
      ),
    );
  }
}
