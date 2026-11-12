import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/event_remote_datasource.dart';
import '../../data/datasources/google_agenda_datasource.dart';
import '../../data/models/event_model.dart';
import '../../domain/indicadores_agenda.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/visao_agenda.dart';

// ── DataSource ──────────────────────────────────────────────────────────────

final eventDataSourceProvider = Provider<EventRemoteDataSource>((ref) {
  return EventRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

// ─── Google Calendar ─────────────────────────────────────────────────────────

final googleAgendaDatasourceProvider = Provider<GoogleAgendaDatasource>((ref) {
  return GoogleAgendaDatasource(ref.watch(apiClientProvider));
});

/// Status da conexão com o Google Calendar (conectado, última sync, erro).
final googleAgendaStatusProvider =
    FutureProvider.autoDispose<GoogleAgendaStatus>((ref) {
      return ref.watch(googleAgendaDatasourceProvider).status();
    });

/// Calendarios da conta Google conectada (tela de configuracao).
final googleCalendariosProvider =
    FutureProvider.autoDispose<List<CalendarioGoogle>>((ref) {
      return ref.watch(googleAgendaDatasourceProvider).calendarios();
    });

// ── Lista (mes/semana/dia/lista) ─────────────────────────────────────────────

class EventListState {
  final List<EventModel> items;
  final bool isLoading;
  final String? error;

  /// Dia em torno do qual a visao e' desenhada.
  final DateTime focusedMonth;
  final VisaoAgenda visao;

  /// Periodo cujos eventos estao em [items].
  final IntervaloAgenda janela;

  EventListState({
    this.items = const [],
    this.isLoading = false,
    this.error,
    required this.focusedMonth,
    this.visao = VisaoAgenda.mes,
    IntervaloAgenda? janela,
  }) : janela = janela ?? janelaDoMes(focusedMonth);

  EventListState copyWith({
    List<EventModel>? items,
    bool? isLoading,
    String? error,
    DateTime? focusedMonth,
    VisaoAgenda? visao,
    IntervaloAgenda? janela,
  }) => EventListState(
    items: items ?? this.items,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    focusedMonth: focusedMonth ?? this.focusedMonth,
    visao: visao ?? this.visao,
    janela: janela ?? this.janela,
  );

  /// Ocorrencias (recorrencias ja' expandidas) da janela carregada.
  late final List<Ocorrencia> ocorrencias = expandirEventos(
    items,
    janela.inicio,
    janela.fim,
  );

  late final Map<DateTime, List<Ocorrencia>> ocorrenciasPorDia = agruparPorDia(
    ocorrencias,
  );

  List<Ocorrencia> ocorrenciasDoDia(DateTime day) =>
      ocorrenciasPorDia[apenasDia(day)] ?? const [];

  late final IndicadoresAgenda indicadores = calcularIndicadores(
    eventos: items,
    janela: janela,
    agora: DateTime.now(),
  );
}

class EventListNotifier extends StateNotifier<EventListState> {
  final EventRemoteDataSource _ds;

  /// Descarta respostas atrasadas quando a pessoa navega rapido.
  int _geracao = 0;

  EventListNotifier(this._ds)
    : super(EventListState(focusedMonth: DateTime.now())) {
    _carregar(state.focusedMonth);
  }

  Future<void> _carregar(DateTime foco) async {
    final janela = janelaDoMes(foco);
    final geracao = ++_geracao;
    state = state.copyWith(
      isLoading: true,
      error: null,
      focusedMonth: foco,
      janela: janela,
    );
    try {
      final result = await _ds.getEvents(
        startDate: _data(janela.inicio),
        endDate: _data(janela.fim),
      );
      // A rota ja' devolve as series iniciadas antes da janela que ainda
      // tem ocorrencia nela; deduplica por id por seguranca.
      final vistos = <String>{};
      final itens = result.items.where((e) => vistos.add(e.id)).toList();
      if (geracao != _geracao) return;
      state = state.copyWith(items: itens, isLoading: false);
    } catch (e) {
      if (geracao != _geracao) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Leva a visao para [dia], recarregando so' quando sai da janela.
  Future<void> irPara(DateTime dia) async {
    final alvo = apenasDia(dia);
    final precisa = !state.janela.cobre(intervaloDaVisao(state.visao, alvo));
    if (precisa) {
      await _carregar(alvo);
    } else {
      state = state.copyWith(focusedMonth: alvo);
    }
  }

  Future<void> mudarVisao(VisaoAgenda v) async {
    state = state.copyWith(visao: v);
    await irPara(state.focusedMonth);
  }

  Future<void> passo(int direcao) =>
      irPara(deslocarFoco(state.visao, state.focusedMonth, direcao));

  Future<void> fetchMonth(DateTime month) => irPara(month);

  Future<void> refresh() => _carregar(state.focusedMonth);

  String _data(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';

  String _pad(int n) => n.toString().padLeft(2, '0');
}

final eventListProvider =
    StateNotifierProvider<EventListNotifier, EventListState>((ref) {
      return EventListNotifier(ref.watch(eventDataSourceProvider));
    });

// ── Detalhe ──────────────────────────────────────────────────────────────────

final eventDetailProvider = FutureProvider.family<EventModel, String>((
  ref,
  id,
) async {
  return ref.watch(eventDataSourceProvider).getEventById(id);
});

// ── Formulário ───────────────────────────────────────────────────────────────

class EventFormState {
  final bool isLoading;
  final String? error;
  final bool success;

  const EventFormState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  EventFormState copyWith({bool? isLoading, String? error, bool? success}) =>
      EventFormState(
        isLoading: isLoading ?? this.isLoading,
        error: error,
        success: success ?? this.success,
      );
}

class EventFormNotifier extends StateNotifier<EventFormState> {
  final EventRemoteDataSource _ds;

  EventFormNotifier(this._ds) : super(const EventFormState());

  Future<EventModel?> save(
    Map<String, dynamic> body,
    String? existingId,
  ) async {
    state = const EventFormState(isLoading: true);
    try {
      final result = existingId != null
          ? await _ds.updateEvent(existingId, body)
          : await _ds.createEvent(body);
      state = const EventFormState(success: true);
      return result;
    } catch (e) {
      state = EventFormState(error: e.toString());
      return null;
    }
  }

  Future<bool> delete(String id) async {
    state = const EventFormState(isLoading: true);
    try {
      await _ds.deleteEvent(id);
      state = const EventFormState(success: true);
      return true;
    } catch (e) {
      state = EventFormState(error: e.toString());
      return false;
    }
  }
}

final eventFormProvider =
    StateNotifierProvider.autoDispose<EventFormNotifier, EventFormState>((ref) {
      return EventFormNotifier(ref.watch(eventDataSourceProvider));
    });
