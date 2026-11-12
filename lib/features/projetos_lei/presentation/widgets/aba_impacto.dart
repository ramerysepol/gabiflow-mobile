import 'package:flutter/material.dart';

import '../../domain/json_ler.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

/// Aba "Impacto" (AnaliseImpacto do analista).
class AbaImpacto extends StatelessWidget {
  const AbaImpacto({super.key, required this.dados});
  final Map<String, dynamic> dados;

  @override
  Widget build(BuildContext context) {
    final orc = mapa(dados['impacto_orcamentario']);
    final pop = mapa(dados['populacao_beneficiada']);
    final imp = mapa(dados['implementacao']);
    final riscos = listaMapas(dados['riscos']);
    final indicadores = listaTextos(dados['indicadores_sucesso']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (orc != null)
          CartaoSecao(
            titulo: 'Impacto orçamentário',
            icone: Icons.attach_money_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CampoTexto('Estimativa anual', texto(orc['estimativa_anual'])),
                CampoTexto('Fonte', texto(orc['fonte_recursos'])),
                if (texto(orc['memoria_calculo']) != null)
                  Text(texto(orc['memoria_calculo'])!),
              ],
            ),
          ),
        if (pop != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'População beneficiada',
            icone: Icons.groups_2_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CampoTexto('Grupo alvo', texto(pop['grupo_alvo'])),
                CampoTexto('Estimativa', texto(pop['estimativa_pessoas'])),
                if (listaTextos(pop['criterios_elegibilidade']).isNotEmpty) ...[
                  const Text(
                    'Critérios',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  ListaMarcadores(listaTextos(pop['criterios_elegibilidade'])),
                ],
              ],
            ),
          ),
        ],
        if (imp != null) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Implementação',
            icone: Icons.event_note_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CampoTexto('Órgão', texto(imp['orgao_responsavel'])),
                CampoTexto('Prazo', texto(imp['prazo_estimado'])),
                if (listaTextos(imp['desafios']).isNotEmpty) ...[
                  const Text(
                    'Desafios',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  ListaMarcadores(listaTextos(imp['desafios'])),
                ],
                if (listaTextos(imp['requisitos']).isNotEmpty) ...[
                  const Text(
                    'Requisitos',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  ListaMarcadores(listaTextos(imp['requisitos'])),
                ],
              ],
            ),
          ),
        ],
        if (riscos.isNotEmpty) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Riscos',
            icone: Icons.warning_amber_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final r in riscos) _Risco(r)],
            ),
          ),
        ],
        if (indicadores.isNotEmpty) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Indicadores de sucesso',
            icone: Icons.insights_outlined,
            child: ListaMarcadores(indicadores),
          ),
        ],
      ],
    );
  }
}

class _Risco extends StatelessWidget {
  const _Risco(this.r);
  final Map<String, dynamic> r;

  @override
  Widget build(BuildContext context) {
    final prob = texto(r['probabilidade']) ?? '';
    final tom = prob == 'alta'
        ? TomVisual.perigo
        : prob == 'media'
        ? TomVisual.aviso
        : TomVisual.sucesso;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            children: [
              PilulaTom(
                (texto(r['tipo']) ?? '').toUpperCase(),
                TomVisual.neutro,
              ),
              PilulaTom(prob, tom),
            ],
          ),
          const SizedBox(height: 4),
          Text(texto(r['descricao']) ?? ''),
          if (texto(r['mitigacao']) != null)
            Text(
              'Mitigação: ${texto(r['mitigacao'])}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
        ],
      ),
    );
  }
}
