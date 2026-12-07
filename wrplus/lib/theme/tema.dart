import 'package:flutter/material.dart';

// Cores da logo
class Cores {
  static const azul = Color(0xFF00327D);
  static const azulClaro = Color(0xFF4A69AD);
  static const laranja = Color(0xFFFF6B2C);
  // Laranja mais escuro para botões, para o texto branco ficar legível
  static const laranjaBotao = Color(0xFFD9531A);
  static const perigo = Color(0xFFC62828);
  static const sucesso = Color(0xFF2E7D32);
  static const fundo = Color(0xFFF5F7FB);
  static const borda = Color(0xFFD5DBE7);
  static const textoSuave = Color(0xFF5F6B7E);
}

// Três tipos de botão: principal (FilledButton), secundário (OutlinedButton) e perigo
final estiloBotaoPerigo = FilledButton.styleFrom(backgroundColor: Cores.perigo);

ThemeData temaWrPlus() {
  final esquema = ColorScheme.fromSeed(seedColor: Cores.azul).copyWith(
    primary: Cores.azul,
    onPrimary: Colors.white,
    secondary: Cores.laranja,
    surface: Colors.white,
    surfaceTint: Colors.transparent,
    outline: const Color(0xFF8A94A8),
    outlineVariant: Cores.borda,
  );
  final formato = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  const tamanho = Size(64, 44);
  OutlineInputBorder borda(Color cor, [double largura = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cor, width: largura),
      );

  return ThemeData(
    colorScheme: esquema,
    primaryColor: Cores.azul,
    scaffoldBackgroundColor: Cores.fundo,
    appBarTheme: const AppBarTheme(backgroundColor: Cores.azul, foregroundColor: Colors.white),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Cores.borda)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: Cores.laranjaBotao, foregroundColor: Colors.white, minimumSize: tamanho, shape: formato),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: Cores.azul, side: const BorderSide(color: Cores.azul), minimumSize: tamanho, shape: formato),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Cores.azul, shape: formato)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: borda(Cores.borda),
      enabledBorder: borda(Cores.borda),
      focusedBorder: borda(Cores.azul, 2),
      errorBorder: borda(Cores.perigo),
      focusedErrorBorder: borda(Cores.perigo, 2),
    ),
    dividerTheme: const DividerThemeData(color: Cores.borda),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    popupMenuTheme: const PopupMenuThemeData(color: Colors.white),
  );
}
