import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/visao_agenda.dart';
import '../providers/event_provider.dart';
import '../widgets/agenda_acoes_evento.dart';
import '../widgets/agenda_barra_visao.dart';
import '../widgets/agenda_grade_horarios.dart';
import '../widgets/agenda_indicadores.dart';
import '../widgets/agenda_lista_corrida.dart';
import '../widgets/agenda_visao_mes.dart';
import '../widgets/google_calendar_card.dart';

class AgendaPage extends ConsumerStatefulWidget {
  const AgendaPage({super.key});

  @override
  ConsumerState<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends ConsumerState<AgendaPage> {
  DateTime _diaSelecionado = DateTime.now();
  final _chaveManha = GlobalKey();

  void _abrir(Ocorrencia o) => context.push('/home/agenda/${o.evento.id}');

  void _segurar(Ocorrencia o) {
    HapticFeedback.mediumImpact();
    mostrarAcoesEvento(context, ref, o);
  }

  /// Ao entrar numa grade de horarios, rola ate' as 07:00.
  void _rolarParaManha() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chaveManha.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, duration: Duration.zero, alignment: 0.1);
      }
    });
  }

  Future<void> _mudarVisao(VisaoAgenda v) async {
    final notifier = ref.read(eventListProvider.notifier);
    final foco = ref.read(eventListProvider).focusedMonth;
    // Ao sair do mes, a visao segue o dia que a pessoa estava olhando.
    if (v != VisaoAgenda.mes && foco.month == _diaSelecionado.month) {
      await notifier.irPara(_diaSelecionado);
    }
    await notifier.mudarVisao(v);
    if (v == VisaoAgenda.dia || v == VisaoAgenda.semana) _rolarParaManha();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(eventListProvider);
    final notifier = ref.read(eventListProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: notifier.refresh,
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: GoogleCalendarCard()),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              SliverToBoxAdapter(
                child: AgendaIndicadores(indicadores: state.indicadores),
              ),
              SliverToBoxAdapter(
                child: AgendaBarraVisao(
                  visao: state.visao,
                  foco: state.focusedMonth,
                  aoMudarVisao: _mudarVisao,
                  aoNavegar: (d) => notifier.passo(d),
                  aoIrParaHoje: () {
                    setState(() => _diaSelecionado = DateTime.now());
                    notifier.irPara(DateTime.now());
                  },
                ),
              ),
              SliverToBoxAdapter(child: _corpo(state, notifier)),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
      // Sem `schedule:create` o botao nem aparece — oferecer e depois recusar
      // com 403 seria pior do que nao oferecer.
      floatingActionButton: SePodeVer(
        permissao: Permissoes.agendaCriar,
        child: FloatingActionButton(
          heroTag: 'fab_agenda',
          onPressed: () {
            HapticFeedback.lightImpact();
            context.push('/home/agenda/new');
          },
          child: const Icon(Icons.add_rounded),
        ),
      ),
    );
  }

  Widget _corpo(EventListState state, EventListNotifier notifier) {
    // Falha de rede/servidor: mostrar o erro com retry em vez de fingir
    // que nao ha compromissos.
    if (state.error != null && state.items.isEmpty && !state.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          children: [
            const AppEmptyState(
              title: 'Não foi possível carregar a agenda',
              subtitle: 'Verifique sua conexão e tente novamente.',
            ),
            TextButton.icon(
              onPressed: notifier.refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (state.isLoading && state.items.isEmpty) {
      return ShimmerSkeleton.card(height: 320);
    }

    final intervalo = intervaloDaVisao(state.visao, state.focusedMonth);
    final dias = [
      for (
        var d = intervalo.inicio;
        d.isBefore(intervalo.fim);
        d = somarDias(d, 1)
      )
        d,
    ];

    switch (state.visao) {
      case VisaoAgenda.mes:
        return AgendaVisaoMes(
          foco: state.focusedMonth,
          diaSelecionado: _diaSelecionado,
          ocorrenciasDoDia: state.ocorrenciasDoDia,
          aoSelecionar: (d) => setState(() => _diaSelecionado = d),
          aoMudarMes: (f) => notifier.irPara(f),
          aoAbrir: _abrir,
          aoSegurar: _segurar,
        );
      case VisaoAgenda.semana:
      case VisaoAgenda.dia:
        return AgendaGradeHorarios(
          dias: dias,
          porDia: state.ocorrenciasPorDia,
          aoAbrir: _abrir,
          aoSegurar: _segurar,
          chaveManha: _chaveManha,
          aoTocarDia: state.visao == VisaoAgenda.semana
              ? (d) {
                  setState(() => _diaSelecionado = d);
                  notifier.irPara(d);
                  _mudarVisao(VisaoAgenda.dia);
                }
              : null,
        );
      case VisaoAgenda.lista:
        return AgendaListaCorrida(
          dias: dias,
          porDia: state.ocorrenciasPorDia,
          aoAbrir: _abrir,
          aoSegurar: _segurar,
        );
    }
  }
}
