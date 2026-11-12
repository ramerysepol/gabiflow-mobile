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

/// Relatorio de uso (web: /dashboard/whatsapp/relatorio-uso). A web nao tem
/// exportacao nesta tela, entao o app tambem nao.
class UsoPage extends ConsumerStatefulWidget {
  const UsoPage({super.key});

  @override
  ConsumerState<UsoPage> createState() => _UsoState();
}

class _UsoState extends ConsumerState<UsoPage> {
  int _dias = 30;

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(temPermissaoProvider(PermissoesGestao.estatisticas));
    if (!pode) return const SemPermissao(titulo: 'Relatório de uso');
    final async = ref.watch(relatorioUsoProvider(_dias));

    return Scaffold(
      appBar: AppBar(title: const Text('Relatório de uso')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(relatorioUsoProvider(_dias));
          await ref
              .read(relatorioUsoProvider(_dias).future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            ChipsEscolha<int>(
              valores: periodosUsoDias,
              atual: _dias,
              rotulo: (d) => '$d dias',
              onMudou: (d) => setState(() => _dias = d),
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
                    onTentar: () => ref.invalidate(relatorioUsoProvider(_dias)),
                  ),
                ),
              ],
              data: (r) => _conteudo(context, r),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(BuildContext context, RelatorioUso r) {
    final cs = Theme.of(context).colorScheme;
    const gap = SizedBox(height: AppSpacing.md);
    final maxAt = r.atendentes.fold<int>(
      1,
      (m, a) => a.conversas > m ? a.conversas : m,
    );
    final maxSent = r.sentimento.values.fold<int>(1, (m, v) => v > m ? v : m);
    return [
      KpiGrade(
        itens: [
          (
            'Total de mensagens',
            inteiroPtBr(r.totalMensagens),
            Icons.chat_outlined,
            cs.primary,
          ),
          (
            'Recebidas',
            inteiroPtBr(r.recebidas),
            Icons.call_received_rounded,
            const Color(0xFF16A34A),
          ),
          (
            'Enviadas',
            inteiroPtBr(r.enviadas),
            Icons.send_rounded,
            const Color(0xFF4F46E5),
          ),
          (
            'Conversas únicas',
            inteiroPtBr(r.conversasUnicas),
            Icons.forum_outlined,
            const Color(0xFF7C3AED),
          ),
          (
            'Contatos únicos',
            inteiroPtBr(r.contatosUnicos),
            Icons.people_outline_rounded,
            const Color(0xFFD97706),
          ),
          (
            'Resp. médio',
            tempoRespostaMinutos(r.tempoRespostaMin),
            Icons.timer_outlined,
            const Color(0xFFEA580C),
          ),
        ],
      ),
      gap,
      CartaoSecao(
        titulo: 'Volume diário de mensagens',
        child: r.diario.isEmpty
            ? const SemDados()
            : GraficoBarrasDuplas(
                pontos: r.diario,
                rotuloA: 'Recebidas',
                rotuloB: 'Enviadas',
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Horários de pico (recebidas)',
        child: MapaCalorHoras(horas: r.horasPico),
      ),
      gap,
      CartaoSecao(
        titulo: 'Status das conversas',
        child: r.status.isEmpty
            ? const SemDados()
            : Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final e in r.status.entries)
                    Chip(
                      label: Text(
                        '${rotuloStatusConversa(e.key)}: ${inteiroPtBr(e.value)}',
                      ),
                    ),
                ],
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Sentimento das mensagens recebidas',
        child: r.sentimento.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final e in r.sentimento.entries)
                    LinhaBarra(
                      rotulo: rotuloSentimento(e.key),
                      valor: e.value,
                      maximo: maxSent,
                      texto: inteiroPtBr(e.value),
                      cor: switch (e.key) {
                        'positivo' => const Color(0xFF16A34A),
                        'negativo' => cs.error,
                        _ => cs.outline,
                      },
                    ),
                ],
              ),
      ),
      gap,
      CartaoSecao(
        titulo: 'Top atendentes',
        child: r.atendentes.isEmpty
            ? const SemDados()
            : Column(
                children: [
                  for (final a in r.atendentes)
                    LinhaBarra(
                      rotulo: a.nome,
                      valor: a.conversas,
                      maximo: maxAt,
                      texto:
                          '${a.conversas} conversas · ${inteiroPtBr(a.mensagens)} msgs',
                    ),
                ],
              ),
      ),
      const SizedBox(height: AppSpacing.lg),
    ];
  }
}
