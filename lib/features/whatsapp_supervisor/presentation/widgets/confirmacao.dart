import 'package:flutter/material.dart';

import '../../../../core/network/friendly_error.dart';

/// Segunda etapa explicita das acoes que alteram conversas reais: mostra o
/// impacto e so' segue com toque em [rotuloConfirmar].
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String rotuloConfirmar,
  bool destrutiva = false,
}) async {
  final cs = Theme.of(context).colorScheme;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(
        destrutiva ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
        color: destrutiva ? cs.error : cs.primary,
      ),
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destrutiva
              ? FilledButton.styleFrom(backgroundColor: cs.error)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(rotuloConfirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}

void avisar(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}

void avisarErro(BuildContext context, Object erro) =>
    avisar(context, mensagemAmigavel(erro));
