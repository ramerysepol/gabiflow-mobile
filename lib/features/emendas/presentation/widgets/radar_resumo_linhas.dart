import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/radar_completo_modelos.dart';
import '../../domain/radar_logica.dart';
import 'emendas_comuns.dart';

/// Números gerais: locais, votos, destinado, demandas abertas e sem local.
class RadarResumoGrade extends StatelessWidget {
  const RadarResumoGrade({super.key, required this.resumo});
  final ResumoRadar resumo;

  @override
  Widget build(BuildContext context) {
    final itens = [
      ('Locais', inteiroBr(resumo.locais)),
      ('Votos', inteiroBr(resumo.votosTotal)),
      ('Destinado', formatarMoedaCompacta(resumo.destinadoTotal)),
      ('Demandas abertas', inteiroBr(resumo.demandasAbertas)),
      ('Não localizadas', inteiroBr(resumo.demandasNaoLocalizadas)),
    ];
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final i in itens)
          Container(
            width: 150,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.$1,
                  style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(i.$2, style: tt.titleMedium),
              ],
            ),
          ),
      ],
    );
  }
}

/// Tabela por local (votos × R$ destinado × demandas) em cartões.
class RadarLinhasLista extends StatelessWidget {
  const RadarLinhasLista({
    super.key,
    required this.linhas,
    required this.escopo,
  });

  final List<LinhaRadar> linhas;
  final String escopo;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return CartaoSecao(
      titulo: escopo == 'bairros' ? 'Por bairro' : 'Por município',
      icone: Icons.table_rows_outlined,
      subtitulo: 'Até $limiteLinhasRadar locais, em ordem de votos',
      child: linhas.isEmpty
          ? const VazioCartao('Nenhum local encontrado.')
          : Column(
              children: [
                for (final l in linhas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text('${l.rankVotos}', style: mutado),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.nome,
                                style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${inteiroBr(l.votos)} votos (${l.pctVotos.toStringAsFixed(1).replaceAll('.', ',')}%)'
                                '${l.reaisPorVoto != null ? ' · ${formatarMoeda(l.reaisPorVoto)}/voto' : ''}',
                                style: mutado,
                              ),
                              Text(
                                'Demandas abertas: ${textoDemandasAbertas(l)} · sem emenda: ${l.demandasSemEmenda}',
                                style: mutado,
                              ),
                              Text('Áreas: ${textoAreas(l)}', style: mutado),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              l.destinado > 0
                                  ? formatarMoedaCompacta(l.destinado)
                                  : 'R\$ 0',
                              style: tt.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: l.destinado > 0 ? null : cs.error,
                              ),
                            ),
                            Text('${l.qtdDestinacoes} dest.', style: mutado),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
