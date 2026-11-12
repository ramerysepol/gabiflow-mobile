import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

/// Dados do envelope (ano, esfera, tipo, valor, nº oficial, autor, função).
class EmendaDadosCard extends StatelessWidget {
  const EmendaDadosCard({super.key, required this.e, this.aoEditar});

  final EmendaDetalhe e;
  final VoidCallback? aoEditar;

  @override
  Widget build(BuildContext context) {
    final b = e.base;
    return CartaoSecao(
      titulo: 'Dados da emenda',
      icone: Icons.description_outlined,
      acao: aoEditar == null
          ? null
          : TextButton.icon(
              onPressed: aoEditar,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar'),
            ),
      child: Column(
        children: [
          _Linha('Ano', '${b.ano}'),
          _Linha('Esfera', rotulo(rotuloEsfera, b.esfera)),
          _Linha('Tipo', rotulo(rotuloTipoEmenda, b.tipo)),
          _Linha('Valor total', formatarMoeda(b.valorTotal)),
          _Linha('Nº oficial', b.numeroOficial),
          _Linha('Autor na fonte', e.autorNome),
          _Linha('Função orçamentária', e.funcaoOrcamentaria),
          _Linha('Observações', e.observacoes),
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);
  final String rotulo;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              rotulo,
              style: tt.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              (valor == null || valor!.isEmpty) ? '—' : valor!,
              style: tt.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
