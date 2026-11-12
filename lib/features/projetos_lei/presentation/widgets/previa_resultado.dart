import 'package:flutter/material.dart';

import '../../domain/json_ler.dart';
import '../../domain/tipo_proposicao.dart';
import 'aba_impacto.dart';
import 'aba_juridica.dart';
import 'aba_pesquisa.dart';
import 'comuns.dart';
import 'documento_projeto.dart';

/// Passo 4: previa do resultado (recomendacao + abas) e botao de salvar.
class PreviaResultado extends StatelessWidget {
  const PreviaResultado({
    super.key,
    required this.resultado,
    required this.salvando,
    required this.aoSalvar,
    this.erro,
  });
  final Map<String, dynamic> resultado;
  final bool salvando;
  final VoidCallback aoSalvar;
  final String? erro;

  @override
  Widget build(BuildContext context) {
    final juridica = mapa(resultado['analise_juridica']);
    final impacto = mapa(resultado['analise_impacto']);
    final pesquisa = mapa(resultado['pesquisa']);
    final meta = mapa(resultado['metadata']);
    final rec = recomendacaoDe(texto(juridica?['recomendacao_final']));
    final ms = decimal(meta?['duration_ms']);

    final abas = <(String, Widget)>[
      ('Projeto', DocumentoProjeto(projetoJson: resultado['projeto'])),
      if (juridica != null) ('Jurídica', AbaJuridica(dados: juridica)),
      if (impacto != null) ('Impacto', AbaImpacto(dados: impacto)),
      if (pesquisa != null) ('Pesquisa', AbaPesquisa(dados: pesquisa)),
    ];

    return DefaultTabController(
      length: abas.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rec != null)
            CartaoSecao(
              titulo: rec.rotulo,
              icone: Icons.gavel_rounded,
              tom: rec.tom,
              child: Text(texto(juridica?['resumo']) ?? ''),
            ),
          const SizedBox(height: 8),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final a in abas) Tab(text: a.$1)],
          ),
          // Altura limitada: o conteudo rola dentro da aba, o botao Salvar
          // continua visivel logo abaixo.
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.55,
            child: TabBarView(
              children: [
                for (final a in abas)
                  ListView(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    children: [a.$2],
                  ),
              ],
            ),
          ),
          if (ms != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Gerado em ${(ms / 1000).toStringAsFixed(1)}s · '
                '${inteiro(meta?['total_tokens']) ?? 0} tokens',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          if (erro != null) ...[BannerErro(erro!), const SizedBox(height: 8)],
          FilledButton.icon(
            onPressed: salvando ? null : aoSalvar,
            icon: salvando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(salvando ? 'Salvando...' : 'Salvar projeto'),
          ),
        ],
      ),
    );
  }
}
