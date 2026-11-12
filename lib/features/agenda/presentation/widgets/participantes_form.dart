import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/participantes_evento.dart';

/// Lista dos participantes do formulário: marcar/desmarcar presença e remover.
class ParticipantesForm extends StatelessWidget {
  const ParticipantesForm({
    super.key,
    required this.participantes,
    required this.aoMudarConfirmado,
    required this.aoRemover,
  });

  final List<ParticipanteForm> participantes;
  final void Function(int indice, bool confirmado) aoMudarConfirmado;
  final ValueChanged<int> aoRemover;

  @override
  Widget build(BuildContext context) {
    if (participantes.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, p) in participantes.indexed)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 4, right: 4),
                leading: Checkbox(
                  value: p.confirmado,
                  onChanged: (v) => aoMudarConfirmado(i, v ?? false),
                ),
                title: Text(
                  p.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  p.confirmado ? 'Presença confirmada' : 'Presença pendente',
                  style: TextStyle(
                    color: p.confirmado ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Remover participante',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => aoRemover(i),
                ),
                onTap: () => aoMudarConfirmado(i, !p.confirmado),
              ),
          ],
        ),
      ),
    );
  }
}
