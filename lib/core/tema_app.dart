import 'package:flutter/material.dart';

class ColoresApp {
  ColoresApp._();

  static const Color marino = Color(0xFF0F172A);
  static const Color primario = Color(0xFF1D4ED8);
  static const Color primarioSuave = Color(0xFFDBEAFE);
  static const Color fondo = Color(0xFFF1F5F9);
  static const Color superficie = Color(0xFFFFFFFF);
  static const Color textoSecundario = Color(0xFF475569);
  static const Color borde = Color(0xFFE2E8F0);

  static const Color seguro = Color(0xFF15803D);
  static const Color seguroSuave = Color(0xFFDCFCE7);
  static const Color alerta = Color(0xFFDC2626);
  static const Color alertaSuave = Color(0xFFFEE2E2);
  static const Color advertencia = Color(0xFFD97706);
  static const Color advertenciaSuave = Color(0xFFFEF3C7);
  static const Color simulado = Color(0xFF7C3AED);
  static const Color simuladoSuave = Color(0xFFEDE9FE);
}

class TemaApp {
  TemaApp._();

  static ThemeData get claro {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: ColoresApp.primario,
      brightness: Brightness.light,
      surface: ColoresApp.superficie,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ColoresApp.fondo,
      appBarTheme: const AppBarTheme(
        backgroundColor: ColoresApp.marino,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: ColoresApp.superficie,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ColoresApp.borde),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}