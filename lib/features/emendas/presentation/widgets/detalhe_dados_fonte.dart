import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

const _fases = [
  ('solicitacao', 'Solicitação'),
  ('indicacao', 'Indicação'),
  ('empenho', 'Empenho'),
  ('liquidacao', 'Liquidação'),
  ('pagamento', 'Pagamento'),
  ('execucao', 'Execução'),
];

/// Código externo, convênio, última importação e datas das fases.
class DetalheDadosFonte extends StatelessWidget {
  const DetalheDadosFonte({super.key, required this.d});

  final DestinacaoDetalhe d;

  @override
  Widget build(BuildContext context) {
    final importacoes = d.eventos.where((e) => e.tipo == 'importacao').toList();
    final ultima = importacoes.isEmpty ? null : importacoes.first;
    final federal = d.base.emendaEsfera == 'federal';
    final campos = <(String, String)>[
      ('Código externo', d.codigoExterno ?? '—'),
      ('Convênio', d.convenioNumero ?? '—'),
      (
        'Última importação',
        ultima != null
            ? '${formatarDataHora(ultima.criadoEm)} · ${ultima.descricao}'
            : federal
            ? 'Nunca importada do Portal da Transparência'
            : 'Esfera sem fonte pública (registro manual)',
      ),
      for (final (chave, nome) in _fases)
        if (d.base.datas[chave] != null)
          (nome, formatarData(lerData(d.base.datas[chave]))),
      if (d.beneficiariosEstimados != null)
        ('Beneficiários estimados', '${d.beneficiariosEstimados}'),
      ('Origem', rotulo(rotuloOrigem, d.base.origem)),
    ];
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Dados da fonte',
      icone: Icons.cloud_download_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (nome, valor) in campos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      nome,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                  Expanded(child: Text(valor, style: tt.bodySmall)),
                ],
              ),
            ),
          if (d.observacoes != null) ...[
            const Divider(height: 20),
            Text(d.observacoes!, style: tt.bodySmall),
          ],
        ],
      ),
    );
  }
}
