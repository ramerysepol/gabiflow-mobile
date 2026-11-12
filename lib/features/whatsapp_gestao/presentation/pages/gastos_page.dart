import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_http.dart';
import '../../data/models/gastos_models.dart';
import '../../domain/formatacao_gestao.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/gestao_comuns.dart';

/// Gastos com a Meta (web: /dashboard/whatsapp/gastos-meta).
class GastosPage extends ConsumerStatefulWidget {
  const GastosPage({super.key});

  @override
  ConsumerState<GastosPage> createState() => _GastosState();
}

class _GastosState extends ConsumerState<GastosPage> {
  late IntervaloGastos _intervalo = intervaloGastosPadrao(DateTime.now());
  bool _habilitando = false;

  Future<void> _escolherPeriodo() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: _intervalo.inicio,
        end: _intervalo.fim,
      ),
    );
    if (r != null) setState(() => _intervalo = (inicio: r.start, fim: r.end));
  }

  Future<void> _habilitar() async {
    final msg = ScaffoldMessenger.of(context);
    setState(() => _habilitando = true);
    try {
      await ref.read(gestaoDataSourceProvider).habilitarAnalytics();
      await Future<void>.delayed(const Duration(seconds: 2));
      ref.invalidate(gastosMetaProvider(_intervalo));
      msg.showSnackBar(
        const SnackBar(content: Text('Template Analytics habilitado.')),
      );
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(textoErro(e))));
    } finally {
      if (mounted) setState(() => _habilitando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(temPermissaoProvider(PermissoesGestao.gastos));
    if (!pode) return const SemPermissao(titulo: 'Gastos com a Meta');
    final async = ref.watch(gastosMetaProvider(_intervalo));

    return Scaffold(
      appBar: AppBar(title: const Text('Gastos com a Meta')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(gastosMetaProvider(_intervalo));
          await ref
              .read(gastosMetaProvider(_intervalo).future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            OutlinedButton.icon(
              onPressed: _escolherPeriodo,
              icon: const Icon(Icons.date_range_rounded),
              label: Text(
                '${formatarData(_intervalo.inicio)} a ${formatarData(_intervalo.fim)}',
              ),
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
                        ref.invalidate(gastosMetaProvider(_intervalo)),
                  ),
                ),
              ],
              data: (g) => _conteudo(context, g),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(BuildContext context, GastosMeta g) {
    final cs = Theme.of(context).colorScheme;
    const gap = SizedBox(height: AppSpacing.md);
    final maxCat = g.categorias.fold<double>(
      0.01,
      (m, c) => c.custoBrl > m ? c.custoBrl : m,
    );
    final local = g.local;
    return [
      if (g.erro != null)
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          decoration: BoxDecoration(
            color: cs.errorContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.erro!, style: TextStyle(color: cs.onErrorContainer)),
              if (g.podeTentarHabilitar)
                TextButton(
                  onPressed: _habilitando ? null : _habilitar,
                  child: Text(
                    _habilitando
                        ? 'Habilitando...'
                        : 'Habilitar Template Analytics',
                  ),
                ),
            ],
          ),
        ),
      if (g.erro == null) ...[
        KpiGrade(
          itens: [
            (
              'Total (R\$)',
              moedaBrl(g.totalBrl),
              Icons.payments_outlined,
              const Color(0xFF16A34A),
            ),
            (
              'Total (US\$)',
              moedaUsd(g.totalUsd),
              Icons.attach_money_rounded,
              cs.primary,
            ),
            (
              'Conversas',
              inteiroPtBr(g.conversas),
              Icons.forum_outlined,
              const Color(0xFF7C3AED),
            ),
            (
              'Média por conversa',
              moedaBrl(g.mediaBrl),
              Icons.calculate_outlined,
              const Color(0xFFD97706),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Cotação do dólar: ${moedaBrl(g.cotacao)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        gap,
        CartaoSecao(
          titulo: 'Custo por categoria',
          child: g.categorias.isEmpty
              ? const SemDados()
              : Column(
                  children: [
                    for (final c in g.categorias)
                      LinhaBarra(
                        rotulo:
                            '${rotuloCategoriaMeta(c.nome)} · ${inteiroPtBr(c.quantidade)}',
                        valor: c.custoBrl,
                        maximo: maxCat,
                        texto: moedaBrl(c.custoBrl),
                      ),
                  ],
                ),
        ),
        gap,
        CartaoSecao(
          titulo: 'Custo por dia',
          child: g.dias.isEmpty
              ? const SemDados()
              : Column(
                  children: [
                    for (final d in g.dias.reversed.take(31))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(diaMes(d.data)),
                        subtitle: Text(
                          '${inteiroPtBr(d.quantidade)} conversas',
                        ),
                        trailing: Text(moedaBrl(d.custoBrl)),
                      ),
                  ],
                ),
        ),
      ],
      if (local != null) ...[
        gap,
        CartaoSecao(
          titulo: 'Campanhas do GabiFlow no período (estimativa)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${local.campanhas} campanha(s) · ${inteiroPtBr(local.enviados)} enviadas · '
                '${inteiroPtBr(local.entregues)} entregues',
              ),
              const SizedBox(height: 6),
              for (final c in local.categorias)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.rotulo),
                  subtitle: Text('${inteiroPtBr(c.entregues)} entregues'),
                  trailing: Text(moedaBrl(c.custoBrl)),
                ),
              Text(
                'Total estimado: ${moedaBrl(local.totalBrl)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
      if (g.nota != null) ...[
        gap,
        Text(g.nota!, style: Theme.of(context).textTheme.bodySmall),
      ],
      const SizedBox(height: AppSpacing.lg),
    ];
  }
}
