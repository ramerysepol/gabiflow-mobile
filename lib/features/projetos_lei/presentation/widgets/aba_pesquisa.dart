import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/json_ler.dart';
import 'comuns.dart';

/// Aba "Pesquisa" (PesquisaContexto do pesquisador).
class AbaPesquisa extends StatelessWidget {
  const AbaPesquisa({super.key, required this.dados});
  final Map<String, dynamic> dados;

  @override
  Widget build(BuildContext context) {
    final leis = listaMapas(dados['leis_similares']);
    final dadosRel = listaTextos(dados['dados_relevantes']);
    final prec = listaMapas(dados['precedentes']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CartaoSecao(
          titulo: 'Leis similares (${leis.length})',
          icone: Icons.menu_book_outlined,
          child: leis.isEmpty
              ? const Text('Nenhuma lei similar identificada.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final l in leis) _Lei(l)],
                ),
        ),
        if (dadosRel.isNotEmpty) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Dados e estatísticas',
            icone: Icons.bar_chart_rounded,
            child: ListaMarcadores(dadosRel),
          ),
        ],
        if (prec.isNotEmpty) ...[
          const SizedBox(height: 10),
          CartaoSecao(
            titulo: 'Precedentes',
            icone: Icons.history_edu_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final p in prec)
                  CampoTexto(
                    texto(p['tipo']) ?? 'Precedente',
                    texto(p['descricao']),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Lei extends StatelessWidget {
  const _Lei(this.l);
  final Map<String, dynamic> l;

  @override
  Widget build(BuildContext context) {
    final url = texto(l['url']);
    final uri = url == null ? null : Uri.tryParse(url);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: texto(l['nome']) ?? 'Lei',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (texto(l['esfera']) != null)
                  TextSpan(
                    text: '  (${texto(l['esfera'])})',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (texto(l['resumo']) != null) Text(texto(l['resumo'])!),
          if (uri != null && uri.hasScheme)
            InkWell(
              onTap: () => launchUrl(uri, mode: LaunchMode.externalApplication),
              child: Text(
                url!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  decoration: TextDecoration.underline,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
