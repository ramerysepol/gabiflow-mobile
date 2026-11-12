import 'package:flutter/material.dart';

/// SnackBar curto; [erro] usa a cor de erro do tema.
void avisar(BuildContext context, String mensagem, {bool erro = false}) {
  final cs = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? cs.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Diálogo de confirmação; devolve true se a pessoa confirmar.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required Widget conteudo,
  String rotuloConfirmar = 'Confirmar',
  bool destrutivo = false,
}) async {
  final cs = Theme.of(context).colorScheme;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: SingleChildScrollView(child: conteudo),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destrutivo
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

/// Tela de falha com botão de tentar de novo.
class EstadoErro extends StatelessWidget {
  const EstadoErro({super.key, required this.mensagem, required this.aoTentar});
  final String mensagem;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: cs.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: aoTentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Caixa de aviso informativa (azul) ou de alerta.
class CaixaAviso extends StatelessWidget {
  const CaixaAviso(this.texto, {super.key, this.alerta = false});
  final String texto;
  final bool alerta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = alerta ? cs.errorContainer : cs.secondaryContainer;
    final on = alerta ? cs.onErrorContainer : cs.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            alerta ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 18,
            color: on,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto, style: TextStyle(fontSize: 13, color: on)),
          ),
        ],
      ),
    );
  }
}
