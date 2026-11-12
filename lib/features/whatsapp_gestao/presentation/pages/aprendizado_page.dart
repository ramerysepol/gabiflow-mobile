import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/aprendizado_logica.dart';
import '../../domain/formatacao_gestao.dart' hide percentual;
import '../../domain/permissoes_gestao.dart';
import '../providers/aprendizado_providers.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';
import '../widgets/rascunho_card.dart';

/// IA Auto-Aprendiz (web: /dashboard/whatsapp/ai-learning).
class AprendizadoPage extends ConsumerStatefulWidget {
  const AprendizadoPage({super.key});

  @override
  ConsumerState<AprendizadoPage> createState() => _State();
}

class _State extends ConsumerState<AprendizadoPage> {
  bool _gerando = false;
  bool _analisando = false;

  void _recarregar() => ref.invalidate(painelIaProvider);

  Future<void> _aprovar(int id, String conteudo) async {
    final ok = await executarComAviso(
      context,
      () => ref.read(aprendizadoDataSourceProvider).aprovar(id, conteudo),
      sucesso: 'Artigo aprovado e adicionado à base de conhecimento',
    );
    if (ok) _recarregar();
  }

  Future<void> _rejeitar(int id, String motivo) async {
    final ok = await executarComAviso(
      context,
      () => ref.read(aprendizadoDataSourceProvider).rejeitar(id, motivo),
      sucesso: 'Artigo rejeitado',
    );
    if (ok) _recarregar();
  }

  Future<void> _gerar() async {
    setState(() => _gerando = true);
    final ok = await executarComAviso(
      context,
      () => ref.read(aprendizadoDataSourceProvider).gerarRascunhos(),
      sucesso: 'Rascunhos gerados',
    );
    if (mounted) setState(() => _gerando = false);
    if (ok) _recarregar();
  }

  Future<void> _analisar() async {
    setState(() => _analisando = true);
    final ok = await executarComAviso(
      context,
      () => ref.read(aprendizadoDataSourceProvider).executarAnalise(),
      sucesso: 'Análise concluída',
    );
    if (mounted) setState(() => _analisando = false);
    if (ok) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.aprendizadoIa))) {
      return const SemPermissao(titulo: 'Aprendizado da IA');
    }
    final async = ref.watch(painelIaProvider);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Aprendizado da IA')),
      body: RefreshIndicator(
        onRefresh: () async {
          _recarregar();
          await ref.read(painelIaProvider.future).then((_) {}, onError: (_) {});
        },
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErroCarregar(erro: e, onTentar: _recarregar),
          data: (p) {
            final ind = p.indicadores ?? const IndicadoresIa();
            final lacunas = soLacunas(p.melhorias);
            final corAceit = corQualidade(nivelTaxa(ind.taxaAceitacao));
            final corTransf = corQualidade(
              nivelTaxa(ind.taxaTransferencia, inverso: true),
            );
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenH),
              children: [
                KpiGrade(
                  itens: [
                    (
                      'Aceitação',
                      fracaoPercentual(ind.taxaAceitacao),
                      Icons.trending_up_rounded,
                      corAceit,
                    ),
                    (
                      'Transferência do bot',
                      fracaoPercentual(ind.taxaTransferencia),
                      Icons.swap_horiz_rounded,
                      corTransf,
                    ),
                    (
                      'Q&A extraídos',
                      inteiroPtBr(ind.totalQa),
                      Icons.question_answer_outlined,
                      const Color(0xFFA855F7),
                    ),
                    (
                      'Artigos',
                      inteiroPtBr(ind.artigosAprovados + ind.artigosPendentes),
                      Icons.menu_book_outlined,
                      const Color(0xFF3B82F6),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${ind.aceitas} de ${ind.sugestoes} sugestões aceitas · ${ind.clusters} clusters · '
                  '${ind.artigosAprovados} artigos aprovados, ${ind.artigosPendentes} pendentes',
                  style: tt.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Artigos pendentes de revisão (${p.rascunhos.length})',
                        style: tt.titleSmall,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _gerando ? null : _gerar,
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: Text(
                        _gerando ? 'Gerando (~1 min)...' : 'Gerar rascunhos',
                      ),
                    ),
                  ],
                ),
                if (p.rascunhos.isEmpty)
                  const SemDados('Nenhum artigo pendente de revisão.'),
                for (final r in p.rascunhos)
                  RascunhoCard(
                    key: ValueKey(r.id),
                    r: r,
                    onAprovar: _aprovar,
                    onRejeitar: _rejeitar,
                  ),
                const SizedBox(height: AppSpacing.md),
                CartaoSecao(
                  titulo: 'Lacunas detectadas (${lacunas.length})',
                  acao: TextButton(
                    onPressed: _analisando ? null : _analisar,
                    child: Text(
                      _analisando ? 'Analisando...' : 'Executar análise',
                    ),
                  ),
                  child: lacunas.isEmpty
                      ? const SemDados(
                          'Nenhuma lacuna detectada. Execute uma análise para verificar.',
                        )
                      : Column(
                          children: [
                            for (final l in lacunas)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xFFF59E0B),
                                ),
                                title: Text(l.texto),
                                subtitle: l.ocorrencias == null
                                    ? null
                                    : Text('${l.ocorrencias} ocorrências'),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                CartaoSecao(
                  titulo: 'Clusters prontos (${p.clusters.length})',
                  child: p.clusters.isEmpty
                      ? const SemDados('Nenhum cluster pronto no momento.')
                      : Column(
                          children: [
                            for (final c in p.clusters)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(c.pergunta),
                                subtitle: Text(
                                  '${c.qa} Q&A · qualidade ${fracaoPercentual(c.qualidade)}',
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
