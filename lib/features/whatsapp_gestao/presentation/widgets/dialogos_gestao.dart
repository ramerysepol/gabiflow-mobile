// Dialogos e avisos compartilhados pelas telas de gestao.
import 'package:flutter/material.dart';

import '../../data/gestao_http.dart';

/// Confirmacao de acao com efeito real. Devolve true se confirmou.
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String rotulo,
  bool perigosa = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Voltar'),
        ),
        FilledButton(
          style: perigosa
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(rotulo),
        ),
      ],
    ),
  );
  return ok == true;
}

void avisar(BuildContext context, String mensagem, {bool erro = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(mensagem),
      backgroundColor: erro ? Theme.of(context).colorScheme.error : null,
    ),
  );
}

/// Executa [acao]; mostra [sucesso] ou o erro. Devolve true se deu certo.
Future<bool> executarComAviso(
  BuildContext context,
  Future<void> Function() acao, {
  required String sucesso,
}) async {
  try {
    await acao();
    if (context.mounted) avisar(context, sucesso);
    return true;
  } catch (e) {
    if (context.mounted) avisar(context, textoErro(e), erro: true);
    return false;
  }
}
