/// Ordem das listas de eventos de um munícipe/demanda: próximos primeiro
/// (do mais perto ao mais longe), depois os passados recentes.
library;

import '../data/models/event_model.dart';
import 'ocorrencias.dart';

/// Um evento é "próximo" se ainda não terminou (fim, ou início quando não há
/// fim). Séries recorrentes contam pelo início gravado.
List<EventModel> ordenarProximosEPassados(
  List<EventModel> eventos,
  DateTime agora, {
  int maxPassados = 5,
}) {
  DateTime? inicio(EventModel e) => DateTime.tryParse(e.startDate)?.toLocal();
  DateTime? fim(EventModel e) {
    final f = e.endDate != null
        ? DateTime.tryParse(e.endDate!)?.toLocal()
        : null;
    if (f != null) return f;
    final i = inicio(e);
    return i == null ? null : fimSemTermino(i, diaTodo: e.diaTodo);
  }

  final proximos = <EventModel>[];
  final passados = <EventModel>[];
  for (final e in eventos) {
    final f = fim(e);
    (f == null || !f.isBefore(agora) ? proximos : passados).add(e);
  }
  int cmp(EventModel a, EventModel b) {
    final x = inicio(a), y = inicio(b);
    if (x == null || y == null) return 0;
    return x.compareTo(y);
  }

  proximos.sort(cmp);
  passados.sort((a, b) => cmp(b, a));
  return [...proximos, ...passados.take(maxPassados)];
}

/// Janela de busca da próxima ocorrência de uma série.
const _horizonteSerie = Duration(days: 366 * 3);

/// Ocorrência que representa [e] hoje: a corrente/próxima (fim >= [agora]) ou,
/// sem ela, a mais recente já passada. Série recorrente usa a expansão da
/// agenda (respeita `recurrence_exception_dates`); evento simples, o próprio
/// horário gravado. Nulo se a data gravada for inválida ou a série não tiver
/// nenhuma ocorrência (todas removidas).
Ocorrencia? ocorrenciaRepresentante(EventModel e, DateTime agora) {
  final ini = DateTime.tryParse(e.startDate)?.toLocal();
  if (ini == null) return null;
  final proximas = expandirEventos([e], agora, agora.add(_horizonteSerie));
  for (final o in proximas) {
    if (!o.fim.isBefore(agora)) return o;
  }
  final passadas = expandirEventos(
    [e],
    ini.subtract(const Duration(days: 1)),
    agora,
  );
  for (var i = passadas.length - 1; i >= 0; i--) {
    if (passadas[i].fim.isBefore(agora)) return passadas[i];
  }
  // Primeira data além do horizonte (ex.: evento daqui a 4 anos): ainda é
  // um compromisso futuro e precisa aparecer na lista.
  if (ini.isAfter(agora)) {
    final futuras = expandirEventos(
      [e],
      ini.subtract(const Duration(days: 1)),
      ini.add(const Duration(days: 366)),
    );
    if (futuras.isNotEmpty) return futuras.first;
  }
  return null;
}

/// Como [ordenarProximosEPassados], mas classificando pela ocorrência
/// representante: série que começou no passado e ainda tem data futura vai em
/// "próximos". Devolve as ocorrências (com o horário a exibir).
List<Ocorrencia> ordenarOcorrenciasVinculadas(
  List<EventModel> eventos,
  DateTime agora, {
  int maxPassados = 5,
}) {
  final proximos = <Ocorrencia>[];
  final passados = <Ocorrencia>[];
  for (final e in eventos) {
    final o = ocorrenciaRepresentante(e, agora);
    if (o == null) continue;
    (o.fim.isBefore(agora) ? passados : proximos).add(o);
  }
  proximos.sort((a, b) => a.inicio.compareTo(b.inicio));
  passados.sort((a, b) => b.inicio.compareTo(a.inicio));
  return [...proximos, ...passados.take(maxPassados)];
}
