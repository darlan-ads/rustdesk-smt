// Marca SMT no cliente: paleta, fonte e ajustes de tema.
//
// Os valores vêm do design system do smt_web (src/lib/theme.ts e
// src/styles.css). Mudou a paleta lá, mude aqui.
//
// O common.dart do upstream só aponta para cá: as constantes de MyTheme usam
// SmtColors e os dois ThemeData passam por `comMarcaSmt()` no fim. Assim uma
// versão nova do RustDesk entra com poucos conflitos. Ver smt/docs/visual.md.
import 'package:flutter/material.dart';

class SmtColors {
  SmtColors._();

  // Vermelho SMT: smt600 é a cor exata da marca.
  static const Color smt50 = Color(0xFFFCF3F3);
  static const Color smt100 = Color(0xFFF8E4E3);
  static const Color smt200 = Color(0xFFEFCAC7);
  static const Color smt300 = Color(0xFFE2A19D);
  static const Color smt400 = Color(0xFFD16861);
  static const Color smt500 = Color(0xFFC13D33);
  static const Color smt600 = Color(0xFF9F2D26);
  static const Color smt700 = Color(0xFF86241D);
  static const Color smt800 = Color(0xFF6B1F19);
  static const Color smt900 = Color(0xFF551B16);
  static const Color smt950 = Color(0xFF33110F);

  // Cinza-azulado "ink": ink800 é o texto, ink50 o fundo das telas.
  static const Color ink25 = Color(0xFFF8F9FB);
  static const Color ink50 = Color(0xFFF1F3F7);
  static const Color ink100 = Color(0xFFEDEFF2);
  static const Color ink200 = Color(0xFFD8DDE3);
  static const Color ink300 = Color(0xFFB9C0CB);
  static const Color ink400 = Color(0xFF8591A3);
  static const Color ink500 = Color(0xFF5F6D81);
  static const Color ink600 = Color(0xFF495465);
  static const Color ink700 = Color(0xFF3C4553);
  static const Color ink800 = Color(0xFF323A45);
  static const Color ink900 = Color(0xFF262D36);
  static const Color ink950 = Color(0xFF1B2027);

  // O erro é um vermelho mais frio que o da marca, para não ler como "ação".
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF387E18);
  static const Color warning = Color(0xFFA84D0D);
  static const Color info = Color(0xFF1C5F96);
}

class SmtTheme {
  SmtTheme._();

  static const String fontFamily = 'Poppins';

  // A Poppins cobre latim (com acentos). Para o que faltar (cirílico, CJK,
  // árabe…) o Flutter tenta estas e, se nenhuma tiver o glifo, cai na
  // fonte de sistema que tiver.
  static const List<String> fontFamilyFallback = [
    'Segoe UI',
    'Helvetica Neue',
    'Roboto',
    'Noto Sans',
    'DejaVu Sans',
  ];

  static const double radius = 8;
  static const double radiusCard = 12;
  static const double radiusDialog = 14;
}

extension SmtThemeData on ThemeData {
  /// Aplica a marca SMT sobre o ThemeData do upstream (claro ou escuro).
  ThemeData comMarcaSmt() {
    final dark = brightness == Brightness.dark;
    final primary = dark ? SmtColors.smt400 : SmtColors.smt600;
    final secondary = dark ? SmtColors.smt500 : SmtColors.smt600;
    final surface = dark ? SmtColors.ink900 : Colors.white;
    final rounded = MaterialStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SmtTheme.radius)),
    );

    ThemeData theme = copyWith(
      colorScheme: colorScheme.copyWith(
        primary: primary,
        secondary: secondary,
        error: SmtColors.error,
        surface: surface,
      ),
      primaryColor: dark ? primaryColor : SmtColors.smt600,
      hoverColor: dark ? SmtColors.ink800 : SmtColors.ink200,
      hintColor: dark ? hintColor : SmtColors.ink400,
      dividerColor: dark ? dividerColor : SmtColors.ink200,
      cardColor: dark ? SmtColors.ink900 : cardColor,
      scaffoldBackgroundColor: dark ? SmtColors.ink950 : scaffoldBackgroundColor,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: dark ? SmtColors.ink100 : SmtColors.ink800,
        selectionColor: dark ? const Color(0x66D16861) : SmtColors.smt200,
        selectionHandleColor: primary,
      ),
      textTheme: _smtTextTheme(textTheme, dark),
      primaryTextTheme: _smtTextTheme(primaryTextTheme, dark),
      dialogTheme: dialogTheme.copyWith(
        backgroundColor: dark ? SmtColors.ink950 : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SmtTheme.radiusDialog),
          side: BorderSide(
            width: 1,
            color: dark ? SmtColors.ink900 : SmtColors.ink200,
          ),
        ),
      ),
      tabBarTheme: tabBarTheme.copyWith(
        labelColor: dark ? tabBarTheme.labelColor : SmtColors.ink900,
        indicatorColor: primary,
      ),
      tooltipTheme: dark
          ? tooltipTheme
          : tooltipTheme.copyWith(
              decoration: BoxDecoration(
                color: SmtColors.ink900,
                borderRadius: BorderRadius.circular(6),
              ),
              textStyle: const TextStyle(
                fontFamily: SmtTheme.fontFamily,
                fontFamilyFallback: SmtTheme.fontFamilyFallback,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
      // Botões: canto 8 e sem sombra (o smt_web usa disableElevation).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: (elevatedButtonTheme.style ?? const ButtonStyle()).copyWith(
          elevation: const MaterialStatePropertyAll(0.0),
          // Desabilitado continua com a cor do upstream.
          backgroundColor: dark
              ? MaterialStateProperty.resolveWith((states) =>
                  states.contains(MaterialState.disabled)
                      ? elevatedButtonTheme.style?.backgroundColor
                          ?.resolve(states)
                      : SmtColors.smt500)
              : null,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: (textButtonTheme.style ?? const ButtonStyle())
            .copyWith(shape: rounded),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: (outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
          foregroundColor:
              dark ? null : const MaterialStatePropertyAll(SmtColors.ink800),
          backgroundColor:
              dark ? const MaterialStatePropertyAll(SmtColors.ink900) : null,
          side: dark
              ? null
              : const MaterialStatePropertyAll(
                  BorderSide(color: SmtColors.ink200)),
        ),
      ),
      popupMenuTheme: popupMenuTheme.copyWith(
        shape: RoundedRectangleBorder(
          side: BorderSide(
              color: dark ? SmtColors.ink800 : SmtColors.ink200, width: 1),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );

    if (dark) {
      theme = theme.copyWith(
        // ignore: deprecated_member_use
        colorScheme: theme.colorScheme.copyWith(background: SmtColors.ink900),
        inputDecorationTheme:
            inputDecorationTheme.copyWith(fillColor: SmtColors.ink900),
      );
    }
    return theme;
  }
}

TextTheme _smtTextTheme(TextTheme base, bool dark) {
  final themed = base.apply(
    fontFamily: SmtTheme.fontFamily,
    fontFamilyFallback: SmtTheme.fontFamilyFallback,
  );
  if (dark) return themed;
  // O upstream escreve em preto 87%/54%; na marca o texto é ink800/ink500.
  TextStyle? ink(TextStyle? s) {
    if (s?.color == Colors.black87) return s!.copyWith(color: SmtColors.ink800);
    if (s?.color == Colors.black54) return s!.copyWith(color: SmtColors.ink500);
    return s;
  }

  return themed.copyWith(
    displayLarge: ink(themed.displayLarge),
    displayMedium: ink(themed.displayMedium),
    displaySmall: ink(themed.displaySmall),
    headlineLarge: ink(themed.headlineLarge),
    headlineMedium: ink(themed.headlineMedium),
    headlineSmall: ink(themed.headlineSmall),
    titleLarge: ink(themed.titleLarge),
    titleMedium: ink(themed.titleMedium),
    titleSmall: ink(themed.titleSmall),
    bodyLarge: ink(themed.bodyLarge),
    bodyMedium: ink(themed.bodyMedium),
    bodySmall: ink(themed.bodySmall),
    labelLarge: ink(themed.labelLarge),
    labelMedium: ink(themed.labelMedium),
    labelSmall: ink(themed.labelSmall),
  );
}
