import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/ocorrencias.dart';
import 'mover_evento.dart';

/// Toque longo num compromisso: abrir, editar e "Mover para…".
/// Cada acao so' aparece com a permissao correspondente (schedule:*).
Future<void> mostrarAcoesEvento(
  BuildContext context,
  WidgetRef ref,
  Ocorrencia ocorrencia,
) {
  final podeEditar = ref.read(temPermissaoProvider(Permissoes.agendaEditar));
  final id = ocorrencia.evento.id;

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                ocorrencia.evento.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.open_in_new_rounded),
            title: const Text('Abrir'),
            onTap: () {
              Navigator.of(ctx).pop();
              context.push('/home/agenda/$id');
            },
          ),
          if (podeEditar) ...[
            ListTile(
              leading: const Icon(Icons.drive_file_move_rounded),
              title: const Text('Mover para…'),
              subtitle: const Text('Escolher nova data e hora'),
              onTap: () {
                Navigator.of(ctx).pop();
                moverEvento(context, ref, ocorrencia);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Editar'),
              onTap: () {
                Navigator.of(ctx).pop();
                context.push('/home/agenda/new?id=$id');
              },
            ),
          ],
        ],
      ),
    ),
  );
}
