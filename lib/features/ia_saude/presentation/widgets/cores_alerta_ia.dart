import 'package:flutter/material.dart';

import '../../domain/situacao_ia.dart';

/// Cor do alerta pela gravidade: vermelho (sem créditos / chave recusada) ou
/// âmbar (demais). Tons mais claros no tema escuro para manter o contraste.
Color corAlertaIa(BuildContext context, SituacaoIa pior) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  if (pior.eCritica) {
    return escuro ? const Color(0xFFFF8A80) : const Color(0xFFC62828);
  }
  return escuro ? const Color(0xFFFFCA28) : const Color(0xFF9A6700);
}

IconData iconeAlertaIa(SituacaoIa pior) =>
    pior.eCritica ? Icons.error_rounded : Icons.warning_amber_rounded;
