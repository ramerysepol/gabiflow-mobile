import 'package:flutter/material.dart';

import '../../data/models/lancamento_models.dart';
import '../../domain/acoes_massa.dart';

/// Barra inferior com as acoes em massa sobre a selecao.
class ListaBarraSelecao extends StatelessWidget {
  const ListaBarraSelecao({
    super.key,
    required this.selecionados,
    required this.podeEditar,
    required this.executando,
    required this.onAcao,
    required this.onLimpar,
  });

  final List<LancamentoResumo> selecionados;
  final bool podeEditar;
  final bool executando;
  final ValueChanged<AcaoMassa> onAcao;
  final VoidCallback onLimpar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = selecionados.length;
    return Material(
      elevation: 8,
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Limpar seleção',
                icon: const Icon(Icons.close_rounded),
                onPressed: executando ? null : onLimpar,
              ),
              Expanded(
                child: Text(
                  '$n selecionado${n == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (executando)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (podeEditar) ...[
                FilledButton.icon(
                  onPressed: () => onAcao(AcaoMassa.pagar),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Marcar pago'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: cs.error),
                  onPressed: () => onAcao(AcaoMassa.cancelar),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text('Cancelar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
