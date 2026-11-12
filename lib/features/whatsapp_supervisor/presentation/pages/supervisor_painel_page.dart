import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../data/models/resumo_models.dart';
import '../../domain/filtros_conversas.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/lista_conversas_provider.dart';
import '../providers/supervisor_providers.dart';
import '../widgets/auto_encerrar_dialog.dart';
import '../widgets/exportar_sheet.dart';
import '../widgets/kpis_supervisor.dart';
import '../widgets/painel_secoes.dart';
import '../widgets/pendentes_lista.dart';
import '../widgets/reatribuir_dialog.dart';

/// Painel do Supervisor: KPIs, SLA/bot/sentimento/equipe e fila de pendencias.
/// Atualiza sozinho a cada 60 s (mesmo intervalo da web).
class SupervisorPainelPage extends ConsumerStatefulWidget {
  const SupervisorPainelPage({super.key});
  @override
  ConsumerState<SupervisorPainelPage> createState() => _State();
}

class _State extends ConsumerState<SupervisorPainelPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) atualizarPainel(ref);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _abrirLista(FiltrosConversas f) {
    ref.read(filtrosConversasProvider.notifier).state = f;
    context.push('/home/whatsapp-supervisor/conversas');
  }

  void _abrirConversa(int id) =>
      context.push('/home/whatsapp-supervisor/conversas/$id');

  @override
  Widget build(BuildContext context) {
    final liberado =
        ref.watch(moduloHabilitadoProvider(Modulos.whatsapp)) &&
        ref.watch(temPermissaoProvider(permissaoSupervisor));
    if (!liberado) return const SemPermissao(titulo: 'Supervisor');

    final resumo = ref.watch(resumoSupervisorProvider);
    final v2 = ref.watch(metricasV2Provider);
    final pend = ref.watch(pendentesRespostaProvider);
    final totalBot = ref.watch(totalComBotProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supervisor'),
        actions: [
          IconButton(
            tooltip: 'Conversas',
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => _abrirLista(FiltrosConversas.vazio),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'auto':
                  mostrarAutoEncerrar(context, ref);
                case 'reatribuir':
                  mostrarReatribuir(context, ref);
                case 'exportar':
                  mostrarExportar(context, ref);
                case 'auditoria':
                  context.push('/home/whatsapp-supervisor/auditoria');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'auto',
                child: Text('Finalização automática'),
              ),
              PopupMenuItem(
                value: 'reatribuir',
                child: Text('Reatribuir fila'),
              ),
              PopupMenuItem(
                value: 'exportar',
                child: Text('Exportar conversas'),
              ),
              PopupMenuItem(
                value: 'auditoria',
                child: Text('Log de auditoria'),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          atualizarPainel(ref);
          await ref
              .read(resumoSupervisorProvider.future)
              .catchError((_) => const ResumoSupervisor());
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            resumo.when(
              loading: () => const _Carregando(),
              error: (e, _) =>
                  _Erro(e, () => ref.invalidate(resumoSupervisorProvider)),
              data: (r) => KpisSupervisor(
                m: r.metricas,
                aoFiltrar: (s) => _abrirLista(FiltrosConversas(status: s)),
              ),
            ),
            const SizedBox(height: 14),
            v2.when(
              loading: () => const _Carregando(),
              error: (e, _) =>
                  _Erro(e, () => ref.invalidate(metricasV2Provider)),
              data: (m) => PainelSecoes(
                m: m,
                totalBot: totalBot,
                aoAbrirConversa: _abrirConversa,
                aoFiltrarSentimento: (s) =>
                    _abrirLista(FiltrosConversas(sentimento: s)),
                aoFiltrarDepartamento: (d) =>
                    _abrirLista(FiltrosConversas(departamento: d)),
                aoVerBot: () => _abrirLista(
                  const FiltrosConversas(status: 'active', apenasBot: true),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Sem resposta há mais de $minutosSemResposta min',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            pend.when(
              loading: () => const _Carregando(),
              error: (e, _) =>
                  _Erro(e, () => ref.invalidate(pendentesRespostaProvider)),
              data: (l) => PendentesLista(itens: l, aoAbrir: _abrirConversa),
            ),
          ],
        ),
      ),
    );
  }
}

class _Carregando extends StatelessWidget {
  const _Carregando();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _Erro extends StatelessWidget {
  const _Erro(this.erro, this.aoTentar);
  final Object erro;
  final VoidCallback aoTentar;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(mensagemAmigavel(erro), textAlign: TextAlign.center),
      TextButton(onPressed: aoTentar, child: const Text('Tentar de novo')),
    ],
  );
}
