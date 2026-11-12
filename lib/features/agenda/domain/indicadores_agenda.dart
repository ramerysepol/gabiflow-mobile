/// Indicadores do topo da Agenda (Hoje, Esta semana, Este mes, Recorrentes,
/// Sinc. Google), como `agenda-kpi-cards.tsx` do painel, calculados com o que
/// ja' foi carregado.
library;

import '../data/models/event_model.dart';
import 'ocorrencias.dart';
import 'visao_agenda.dart';

class IndicadoresAgenda {
  const IndicadoresAgenda({
    this.hoje,
    this.semana,
    this.mes,
    required this.recorrentes,
    required this.sincronizados,
  });

  /// Nulos quando a janela carregada nao cobre o periodo (a pessoa navegou
  /// para outro mes) — melhor mostrar "—" do que um numero incompleto.
  final int? hoje;
  final int? semana;
  final int? mes;
  final int recorrentes;
  final int sincronizados;
}

/// [janela] e' o periodo cujos [eventos] foram carregados.
IndicadoresAgenda calcularIndicadores({
  required List<EventModel> eventos,
  required IntervaloAgenda janela,
  required DateTime agora,
}) {
  final dia = intervaloDaVisao(VisaoAgenda.dia, agora);
  final semana = intervaloDaVisao(VisaoAgenda.semana, agora);
  final mes = intervaloDaVisao(VisaoAgenda.mes, agora);

  int? contar(IntervaloAgenda r) {
    if (!janela.cobre(r)) return null;
    // Conta pelo inicio da ocorrencia (como o painel conta startDate), sem
    // repetir evento de varios dias.
    return expandirEventos(
      eventos,
      r.inicio,
      r.fim,
    ).where((o) => r.contem(o.inicio)).length;
  }

  return IndicadoresAgenda(
    hoje: contar(dia),
    semana: contar(semana),
    mes: contar(mes),
    recorrentes: eventos
        .where((e) => (e.recurrenceRule ?? '').trim().isNotEmpty)
        .length,
    sincronizados: eventos.where((e) => e.sincronizadoGoogle).length,
  );
}
