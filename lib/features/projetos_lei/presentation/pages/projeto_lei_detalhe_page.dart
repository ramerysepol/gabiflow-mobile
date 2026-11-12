import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../domain/permissoes_projetos.dart';
import '../../domain/tipo_proposicao.dart';
import '../providers/projetos_lei_providers.dart';
import '../widgets/aba_impacto.dart';
import '../widgets/aba_juridica.dart';
import '../widgets/aba_pesquisa.dart';
import '../widgets/aba_tramitacao.dart';
import '../widgets/acoes_projeto.dart';
import '../widgets/cabecalho_projeto.dart';
import '../widgets/comuns.dart';
import '../widgets/documento_projeto.dart';
import '../widgets/revisoes_card.dart';

/// Detalhe do projeto com abas (Projeto, Analise Juridica, Impacto, Pesquisa,
/// Tramitacao oficial) e acoes (PDF, status, numero, editar, excluir).
class ProjetoLeiDetalhePage extends ConsumerWidget {
  const ProjetoLeiDetalhePage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesProjetos.listar))) {
      return const SemPermissao(titulo: 'Projeto de Lei');
    }
    final det = ref.watch(projetoDetalheProvider(id));
    return det.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Projeto')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Projeto')),
        body: EstadoErro(
          erro: e is ErroProjetosLei ? e.mensagem : e,
          aoTentar: () => ref.invalidate(projetoDetalheProvider(id)),
        ),
      ),
      data: (p) => _Conteudo(p: p),
    );
  }
}

class _Conteudo extends ConsumerWidget {
  const _Conteudo({required this.p});
  final ProjetoLeiDetalhe p;

  Future<void> _excluir(BuildContext context, WidgetRef ref) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir projeto?',
      mensagem: 'Esta ação não pode ser desfeita pelo aplicativo.',
      confirmar: 'Excluir',
      perigoso: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(projetosLeiDataSourceProvider).excluir(p.id);
      ref.invalidate(listaProjetosProvider);
      if (context.mounted) context.pop();
    } on ErroProjetosLei catch (e) {
      if (context.mounted) avisar(context, e.mensagem);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeEditar = ref.watch(
      temPermissaoProvider(PermissoesProjetos.editar),
    );
    final podeExcluir = ref.watch(
      temPermissaoProvider(PermissoesProjetos.excluir),
    );
    final acoes = AcoesProjeto(context, ref, p);
    final leve = proposicaoLeve(p.projetoJson);

    final abas = <(String, Widget)>[
      (
        rotuloTipoProposicao(p.tipoProposicao),
        _abaProjeto(context, ref, acoes, podeEditar),
      ),
      if (!leve && p.analiseJuridica != null)
        ('Análise Jurídica', _Rolavel(AbaJuridica(dados: p.analiseJuridica!))),
      if (!leve && p.analiseImpacto != null)
        ('Impacto', _Rolavel(AbaImpacto(dados: p.analiseImpacto!))),
      if (!leve && p.pesquisa != null)
        ('Pesquisa', _Rolavel(AbaPesquisa(dados: p.pesquisa!))),
      (
        'Tramitação',
        _Rolavel(
          AbaTramitacao(
            proposicaoId: p.proposicaoLegislativaId,
            status: p.status,
          ),
        ),
      ),
    ];

    return DefaultTabController(
      length: abas.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(rotuloTipoProposicao(p.tipoProposicao)),
          actions: [
            if (podeEditar)
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => irParaEditar(context, p.id),
              ),
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'pdf':
                    acoes.pdf(compartilhar: false);
                  case 'compartilhar':
                    acoes.pdf(compartilhar: true);
                  case 'copiar':
                    acoes.copiarTexto();
                  case 'excluir':
                    _excluir(context, ref);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'pdf', child: Text('Abrir PDF')),
                const PopupMenuItem(
                  value: 'compartilhar',
                  child: Text('Compartilhar PDF'),
                ),
                const PopupMenuItem(
                  value: 'copiar',
                  child: Text('Copiar texto'),
                ),
                if (podeExcluir)
                  const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final a in abas) Tab(text: a.$1)],
          ),
        ),
        body: TabBarView(children: [for (final a in abas) a.$2]),
      ),
    );
  }

  Widget _abaProjeto(
    BuildContext context,
    WidgetRef ref,
    AcoesProjeto acoes,
    bool podeEditar,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(projetoDetalheProvider(p.id));
        ref.invalidate(revisoesProjetoProvider(p.id));
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          CabecalhoProjeto(
            p: p,
            aoMudarStatus: podeEditar ? acoes.alterarStatus : null,
            aoInformarNumero: podeEditar ? acoes.informarNumero : null,
          ),
          DocumentoProjeto(projetoJson: p.projetoJson),
          const SizedBox(height: 16),
          RevisoesCard(
            projetoId: p.id,
            podeRestaurar: podeEditar,
            aoRestaurar: () => ref.invalidate(projetoDetalheProvider(p.id)),
          ),
        ],
      ),
    );
  }
}

class _Rolavel extends StatelessWidget {
  const _Rolavel(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
    children: [child],
  );
}
