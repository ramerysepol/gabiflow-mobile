import 'package:flutter/material.dart';

import '../../domain/json_ler.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

/// Aba "Analise Juridica" (AnaliseJuridica do revisor).
class AbaJuridica extends StatelessWidget {
  const AbaJuridica({super.key, required this.dados});
  final Map<String, dynamic> dados;

  @override
  Widget build(BuildContext context) {
    final c = mapa(dados['constitucionalidade']);
    final comp = mapa(dados['competencia_legislativa']);
    final conf = mapa(dados['conflito_normativo']);
    final tec = mapa(dados['tecnica_legislativa']);
    final rec = recomendacaoDe(texto(dados['recomendacao_final']));
    final nota = decimal(tec?['nota']);
    final conflitos = listaMapas(conf?['leis_conflitantes']);
    final temConflito = booleano(conf?['existe']) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rec != null)
          CartaoSecao(
            titulo: rec.rotulo,
            icone: Icons.gavel_rounded,
            tom: rec.tom,
            child: Text(texto(dados['resumo']) ?? ''),
          ),
        if (c != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Constitucionalidade',
            icone: (booleano(c['compativel']) ?? false)
                ? Icons.check_circle_outline
                : Icons.cancel_outlined,
            tom: (booleano(c['compativel']) ?? false)
                ? TomVisual.sucesso
                : TomVisual.perigo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fundamentos',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                ListaMarcadores(listaTextos(c['fundamentos'])),
                if (listaTextos(c['ressalvas']).isNotEmpty) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Ressalvas',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  ListaMarcadores(listaTextos(c['ressalvas'])),
                ],
              ],
            ),
          ),
        ],
        if (comp != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Competência legislativa',
            icone: (booleano(comp['adequada']) ?? false)
                ? Icons.check_circle_outline
                : Icons.cancel_outlined,
            tom: (booleano(comp['adequada']) ?? false)
                ? TomVisual.sucesso
                : TomVisual.perigo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texto(comp['justificativa']) ?? ''),
                const SizedBox(height: 4),
                CampoTexto('Base legal', texto(comp['base_legal'])),
              ],
            ),
          ),
        ],
        if (conf != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Conflito normativo',
            icone: temConflito
                ? Icons.cancel_outlined
                : Icons.check_circle_outline,
            tom: temConflito ? TomVisual.perigo : TomVisual.sucesso,
            child: temConflito
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final l in conflitos)
                        CampoTexto(
                          texto(l['lei']) ?? 'Lei',
                          texto(l['conflito']),
                        ),
                    ],
                  )
                : const Text('Nenhum conflito normativo identificado.'),
          ),
        ],
        if (tec != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo:
                'Técnica legislativa${nota == null ? '' : ' (nota ${nota.toStringAsFixed(nota % 1 == 0 ? 0 : 1)}/10)'}',
            icone: Icons.rule_rounded,
            tom: nota == null
                ? null
                : (nota >= 7 ? TomVisual.sucesso : TomVisual.perigo),
            child: ListaMarcadores(listaTextos(tec['observacoes'])),
          ),
        ],
      ],
    );
  }
}
