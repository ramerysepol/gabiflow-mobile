import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/estatisticas_models.dart';
import '../../domain/formatacao_gestao.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/gestao_comuns.dart';
import '../widgets/grafico_barras_duplas.dart';

/// Estatisticas de atendimento (web: /dashboard/whatsapp/estatisticas).
class EstatisticasPage extends ConsumerStatefulWidget {
  const EstatisticasPage({super.key});

  @override
  ConsumerState<EstatisticasPage> createState() => _EstatisticasState();
}

class _EstatisticasState extends ConsumerState<EstatisticasPage> {
  PeriodoEstatisticas _periodo = PeriodoEstatisticas.mes;

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(temPermissaoProvider(PermissoesGestao.estatisticas));
    if (!pode) return const SemPermissao(titulo: 'Estatísticas');
    final async = ref.watch(estatisticasProvider(_periodo));

    return Scaffold(
      appBar: AppBar(title: const Text('Estatísticas')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(estatisticasProvider(_periodo));
          await ref
              .read(estatisticasProvider(_periodo).future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            ChipsEscolha<PeriodoEstatisticas>(
              valores: PeriodoEstatisticas.values,
              atual: _periodo,
              rotulo: (p) => p.rotulo,
              onMudou: (p) => setState(() => _periodo = p),
            ),
            const SizedBox(height: AppSpacing.md),
            ...async.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SizedBox(
                  height: 260,
                  child: ErroCarregar(
                    erro: e,
                    onTentar: () =>
                        ref.invalidate(estatisticasProvider(_periodo)),
                  ),
                ),
              ],
              data: (s) => _conteudo(context, s),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(BuildContext context, Estatisticas s) {
    final cs = Theme.of(context).colorScheme;
    const gap = SizedBox(height: AppSpacing.md);
    final maxStatus = s.status.values.fold<int>(1, (m, v) => v > m ? v : m);
    final tipos = s.tipos.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxTipo = tipos.isEmpty ? 1 : tipos.first.value;
    final maxAt = s.atendentes.fold<int>(
      1,
      (m, a) => a.conversas > m ? a.conversas : m,
    );
    return [
      KpiGrade(
        itens: [
          (
            'Conversas',
            inteiroPtBr(s.r('total_conversas')),
            Icons.chat_outlined,
            cs.primary,
          ),
          (
            'Mensagens',
            inteiroPtBr(s.r('total_mensagens')),
            Icons.forum_outlined,
            const Color(0xFF7C3AED),
          ),
          (
            'Contatos únicos',
            inteiroPtBr(s.r('contatos_unicos')),
            Icons.people_outline_rounded,
            const Color(0xFFD97706),
          ),
          (
            'Tempo de resposta',
            tempoRespostaSegundos(s.r('tempo_resposta_medio_segundos')),
            Icons.timer_outlined,
            const Color(0xFFEA580C),
          ),
          (
            'Mensagens do bot',
            inteiroPtBr(s.r('mensagens_bot')),
            Icons.smart_toy_outlined,
            const Color(0xFF0D9488),
          ),
          (
            'Taxa de entrega',
            percentual(s.r('taxa_entrega')),
            Icons.done_all_rounded,
            const Color(0xFF16A34A),
          ),
          (
            'Taxa de leitura',
            percentual(s.r('taxa_leitura')),
            Icons.visibility_outlined,
            const Color(0xFF0284C7),
          ),
        ],
      ),
      gap,
      CartaoSecao(
        titulo: 'Conversas por dia',
        child: s.conversasPorDia.isEmpty
            ? const SemDados()
            : GraficoBarrasDuplas(
                pontos: s.conversasPorDia,
                rotuloA: 'Total',
                rotuloB: 'Fechadas',
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Mensagens por dia',
        child: s.mensagensPorDia.isEmpty
            ? const SemDados()
            : GraficoBarrasDuplas(
                pontos: s.mensagensPorDia,
                rotuloA: 'Recebidas',
                rotuloB: 'Enviadas',
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Conversas por status',
        child: s.status.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final e in s.status.entries)
                    LinhaBarra(
                      rotulo: rotuloStatusConversa(e.key),
                      valor: e.value,
                      maximo: maxStatus,
                      texto: inteiroPtBr(e.value),
                    ),
                ],
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Entrega e leitura',
        child: Column(
          children: [
            LinhaBarra(
              rotulo: 'Vinculadas a munícipes',
              valor: s.r('vinculados_constituintes'),
              maximo: s.r('total_conversas'),
              texto:
                  '${inteiroPtBr(s.r('vinculados_constituintes'))} de ${inteiroPtBr(s.r('total_conversas'))}',
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Média de mensagens por conversa'),
                  Text(
                    s
                        .r('media_mensagens_por_conversa')
                        .toStringAsFixed(1)
                        .replaceAll('.', ','),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            LinhaBarra(
              rotulo: 'Entrega',
              valor: s.r('taxa_entrega'),
              maximo: 100,
              texto: percentual(s.r('taxa_entrega')),
            ),
            LinhaBarra(
              rotulo: 'Leitura',
              valor: s.r('taxa_leitura'),
              maximo: 100,
              texto: percentual(s.r('taxa_leitura')),
            ),
            LinhaBarra(
              rotulo: 'Falhas',
              valor: s.r('mensagens_falharam'),
              maximo: s.r('mensagens_enviadas'),
              texto: inteiroPtBr(s.r('mensagens_falharam')),
              cor: cs.error,
            ),
          ],
        ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Tipos de mensagem',
        child: tipos.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final e in tipos)
                    LinhaBarra(
                      rotulo: _tipo(e.key),
                      valor: e.value,
                      maximo: maxTipo,
                      texto: inteiroPtBr(e.value),
                    ),
                ],
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Atendentes',
        child: s.atendentes.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final a in s.atendentes)
                    LinhaBarra(
                      rotulo: a.nome,
                      valor: a.conversas,
                      maximo: maxAt,
                      texto:
                          '${a.conversas} conversas · ${a.fechadas} fechadas '
                          '(${a.taxaResolucao}%)',
                      rodape:
                          '${inteiroPtBr(a.mensagensEnviadas)} msgs enviadas · '
                          'resposta ${tempoRespostaSegundos(a.tempoRespostaSegundos)}',
                    ),
                ],
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Contatos mais ativos',
        child: s.topContatos.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final c in s.topContatos)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.nome.isEmpty ? c.telefone : c.nome),
                      subtitle: c.nome.isEmpty ? null : Text(c.telefone),
                      trailing: Text('${inteiroPtBr(c.mensagens)} msgs'),
                    ),
                ],
              ),
      ),
      const SizedBox(height: AppSpacing.lg),
    ];
  }

  String _tipo(String k) => switch (k) {
    'texto' => 'Texto',
    'imagem' => 'Imagem',
    'audio' => 'Áudio',
    'documento' => 'Documento',
    'video' => 'Vídeo',
    _ => k,
  };
}
