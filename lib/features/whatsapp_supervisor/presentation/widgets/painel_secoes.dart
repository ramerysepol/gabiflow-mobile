import 'package:flutter/material.dart';

import '../../data/models/metricas_v2_models.dart';
import 'secao_desempenho.dart';
import 'secao_sentimento.dart';
import 'secao_sla_bot.dart';

enum AbaPainel { sla, bot, sentimento, departamentos, atendentes, fila }

extension on AbaPainel {
  String get rotulo => switch (this) {
    AbaPainel.sla => 'SLA',
    AbaPainel.bot => 'Bot',
    AbaPainel.sentimento => 'Sentimento',
    AbaPainel.departamentos => 'Departamentos',
    AbaPainel.atendentes => 'Atendentes',
    AbaPainel.fila => 'Fila',
  };
}

/// Abas de metricas (mesmas da web) com um seletor de chips.
class PainelSecoes extends StatefulWidget {
  const PainelSecoes({
    super.key,
    required this.m,
    required this.totalBot,
    required this.aoAbrirConversa,
    required this.aoFiltrarSentimento,
    required this.aoFiltrarDepartamento,
    required this.aoVerBot,
  });
  final MetricasV2 m;
  final int totalBot;
  final void Function(int id) aoAbrirConversa;
  final void Function(String) aoFiltrarSentimento;
  final void Function(String) aoFiltrarDepartamento;
  final VoidCallback aoVerBot;

  @override
  State<PainelSecoes> createState() => _PainelSecoesState();
}

class _PainelSecoesState extends State<PainelSecoes> {
  AbaPainel _aba = AbaPainel.sla;

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final a in AbaPainel.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          a == AbaPainel.sla && m.slaViolados.isNotEmpty
                              ? 'SLA (${m.slaViolados.length})'
                              : a.rotulo,
                        ),
                        selected: _aba == a,
                        onSelected: (_) => setState(() => _aba = a),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            switch (_aba) {
              AbaPainel.sla => SecaoSla(
                itens: m.slaViolados,
                aoAbrir: widget.aoAbrirConversa,
              ),
              AbaPainel.bot => SecaoBot(
                total: widget.totalBot,
                aoVer: widget.aoVerBot,
              ),
              AbaPainel.sentimento => SecaoSentimento(
                m: m,
                aoFiltrar: widget.aoFiltrarSentimento,
              ),
              AbaPainel.departamentos => SecaoDepartamentos(
                itens: m.departamentos,
                aoFiltrar: widget.aoFiltrarDepartamento,
              ),
              AbaPainel.atendentes => SecaoAgentes(itens: m.agentes),
              AbaPainel.fila => SecaoFila(
                itens: m.fila,
                aoAbrir: widget.aoAbrirConversa,
              ),
            },
          ],
        ),
      ),
    );
  }
}
