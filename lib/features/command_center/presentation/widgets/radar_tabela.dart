import 'package:flutter/material.dart';

import '../../../electoral_data/presentation/widgets/numero_formatado.dart';
import '../../data/models/ia_models.dart';
import '../../domain/radar_logica.dart';

/// Tabela "Todos os municípios" do Radar, com ordenação por coluna.
class RadarTabela extends StatefulWidget {
  const RadarTabela({super.key, required this.municipios});
  final List<IaRadarMunicipio> municipios;

  @override
  State<RadarTabela> createState() => _RadarTabelaState();
}

class _RadarTabelaState extends State<RadarTabela> {
  OrdemRadar _ordem = OrdemRadar.score;

  static const _rotulos = {
    OrdemRadar.score: 'Score',
    OrdemRadar.votos: 'Votos',
    OrdemRadar.constituintes: 'Constituintes',
    OrdemRadar.demandas: 'Demandas',
    OrdemRadar.nome: 'Nome',
  };

  Color _cor(String c) => switch (c) {
    'forte' => Colors.green.shade700,
    'moderada' => Colors.blue.shade700,
    'apenas_votos' => Colors.red.shade700,
    _ => Colors.grey.shade600,
  };

  @override
  Widget build(BuildContext context) {
    if (widget.municipios.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lista = ordenarRadar(widget.municipios, _ordem);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            'Todos os municípios (${lista.length})',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final o in OrdemRadar.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(_rotulos[o]!),
                    selected: _ordem == o,
                    onSelected: (_) => setState(() => _ordem = o),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final m in lista)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.nomeMunicipio,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${formatarNumero(m.votos)} votos · ${m.constituintes} constit. · ${m.demandas} demandas',
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatarDecimal(m.score),
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      rotuloClassificacaoRadar(m.classificacao),
                      style: tt.labelSmall?.copyWith(
                        color: _cor(m.classificacao),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
