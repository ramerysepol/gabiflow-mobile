import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/supervisor_logica.dart';
import '../providers/supervisor_providers.dart';
import 'confirmacao.dart';

/// Encerramento em massa. Devolve true quando algo foi encerrado.
Future<bool> mostrarEncerrar(
  BuildContext context,
  WidgetRef ref,
  List<int> ids,
) async {
  final motivo = TextEditingController(
    text: 'Finalizado em massa pelo supervisor',
  );
  final seguir = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Encerrar ${plural(ids.length, 'conversa', 'conversas')}'),
      content: TextField(
        controller: motivo,
        maxLength: 500,
        decoration: const InputDecoration(
          labelText: 'Motivo do encerramento',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  final texto = motivo.text.trim();
  motivo.dispose();
  if (seguir != true || !context.mounted) return false;

  final ok = await confirmarAcao(
    context,
    titulo: 'Encerrar conversas?',
    texto:
        '${textoConfirmacaoEmMassa(verbo: 'encerrar', quantidade: ids.length)} '
        'Para reabrir, será preciso fazer isso conversa por conversa.',
    rotuloConfirmar: 'Encerrar ${ids.length}',
    destrutiva: true,
  );
  if (!ok || !context.mounted) return false;
  try {
    final r = await ref
        .read(supervisorDataSourceProvider)
        .encerrarEmMassa(ids: ids, motivo: texto);
    if (context.mounted) {
      avisar(
        context,
        plural(r.afetadas, 'conversa encerrada', 'conversas encerradas'),
      );
    }
    return r.afetadas > 0;
  } catch (e) {
    if (context.mounted) avisarErro(context, e);
    return false;
  }
}
