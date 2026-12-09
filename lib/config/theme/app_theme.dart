import 'package:flutter/material.dart';

class AppTheme {
  ThemeData getTheme() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFF59E0B), // Ámbar cinematográfico
        scaffoldBackgroundColor: const Color(0xFF0B0D12), // Fondo oscuro profundo
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B0D12),
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF131720),
          indicatorColor: const Color(0xFFF59E0B).withOpacity(0.2),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      );
}