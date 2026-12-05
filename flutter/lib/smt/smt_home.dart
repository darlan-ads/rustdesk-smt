// Marca SMT na tela principal do desktop (desktop_home_page.dart).
import 'package:flutter/material.dart';

import 'smt_theme.dart';

/// Largura da coluna da esquerda (ID/senha). 20 px a mais que os 200 do
/// upstream, para o cartão não roubar espaço do ID.
const double kSmtHomeLeftPaneWidth = 220;

/// Cartão branco (ink950 no escuro) em volta do ID e da senha, no lugar dos
/// blocos soltos sobre o fundo cinza.
Widget smtCartaoId(
    BuildContext context, List<Widget> Function(BuildContext) children) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  final fundo = dark ? SmtColors.ink950 : Colors.white;
  return Container(
    margin: const EdgeInsets.only(left: 10, right: 10, top: 8, bottom: 4),
    padding: const EdgeInsets.only(top: 6),
    decoration: BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(SmtTheme.radiusCard),
      border: Border.all(color: dark ? SmtColors.ink800 : SmtColors.ink200),
    ),
    // Os blocos do upstream contam com o fundo da coluna: o campo do ID e o
    // da senha são "filled" com a cor dela, e o botão de menu usa
    // colorScheme.background parado e scaffoldBackgroundColor no hover.
    child: Theme(
      data: theme.copyWith(
        inputDecorationTheme:
            theme.inputDecorationTheme.copyWith(fillColor: fundo),
        // ignore: deprecated_member_use
        colorScheme: theme.colorScheme.copyWith(background: fundo),
        scaffoldBackgroundColor: dark ? SmtColors.ink800 : SmtColors.ink100,
      ),
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children(context),
        ),
      ),
    ),
  );
}
