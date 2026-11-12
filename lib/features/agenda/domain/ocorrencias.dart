/// Expansao de eventos recorrentes em ocorrencias dentro de um intervalo —
/// o que o plugin rrule do FullCalendar faz no painel.
///
/// As datas sao calculadas em horario local (relogio de parede), entao uma
/// reuniao as 09:00 continua as 09:00 apos a virada do horario de verao.
library;

import '../data/models/event_model.dart';
import 'regra_recorrencia.dart';

/// Uma aparicao de um evento na agenda (a unica, ou uma de varias).
class Ocorrencia {
  const Ocorrencia({
    required this.evento,
    required this.inicio,
    required this.fim,
    this.recorrente = false,
  });

  final EventModel evento;
  final DateTime inicio;
  final DateTime fim;
  final bool recorrente;

  bool get diaTodo => evento.diaTodo;
}

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

/// Fim efetivo de um evento SEM data de término: o próprio início, exceto no
/// de dia inteiro, que vale até o último instante daquele dia.
DateTime fimSemTermino(DateTime inicio, {required bool diaTodo}) => diaTodo
    ? DateTime(
        inicio.year,
        inicio.month,
        inicio.day + 1,
      ).subtract(const Duration(milliseconds: 1))
    : inicio;

/// Datas de inicio das ocorrencias de [regra] que caem em [de, ate).
/// [inicio] e' o inicio do evento original (primeira ocorrencia).
List<DateTime> gerarOcorrencias({
  required DateTime inicio,
  required RegraRecorrencia regra,
  required DateTime de,
  required DateTime ate,
  int limitePeriodos = 6000,
}) {
  final resultado = <DateTime>[];
  final limite = regra.ate;
  final h = inicio.hour, mi = inicio.minute;

  // Pula periodos que terminam antes de `de` — so' quando nao ha COUNT, que
  // precisa contar desde a primeira ocorrencia.
  var n = 0;
  if (regra.quantidade == null && de.isAfter(inicio)) {
    final dias = _dia(de).difference(_dia(inicio)).inDays;
    final salto = switch (regra.frequencia) {
      FrequenciaRecorrencia.diaria => dias,
      FrequenciaRecorrencia.semanal => dias ~/ 7,
      FrequenciaRecorrencia.mensal => dias ~/ 31,
      FrequenciaRecorrencia.anual => dias ~/ 366,
    };
    n = (salto ~/ regra.intervalo) - 1;
    if (n < 0) n = 0;
  }

  var emitidas = 0;

  for (var i = 0; i < limitePeriodos; i++, n++) {
    final periodo = n * regra.intervalo;
    final candidatas = _candidatas(inicio, regra, periodo, h, mi);
    if (_inicioPeriodo(inicio, regra, periodo).isAfter(ate)) break;

    for (final c in candidatas) {
      if (c.isBefore(inicio)) continue;
      if (limite != null && c.isAfter(limite)) return resultado;
      if (regra.quantidade != null && emitidas >= regra.quantidade!) {
        return resultado;
      }
      emitidas++;
      if (!c.isBefore(de) && c.isBefore(ate)) resultado.add(c);
    }
    if (regra.quantidade != null && emitidas >= regra.quantidade!) break;
  }
  return resultado;
}

DateTime _inicioPeriodo(DateTime ini, RegraRecorrencia r, int periodo) =>
    switch (r.frequencia) {
      FrequenciaRecorrencia.diaria => DateTime(
        ini.year,
        ini.month,
        ini.day + periodo,
      ),
      FrequenciaRecorrencia.semanal => DateTime(
        ini.year,
        ini.month,
        ini.day - (ini.weekday - 1) + periodo * 7,
      ),
      FrequenciaRecorrencia.mensal => DateTime(
        ini.year,
        ini.month + periodo,
        1,
      ),
      FrequenciaRecorrencia.anual => DateTime(ini.year + periodo, 1, 1),
    };

List<DateTime> _candidatas(
  DateTime ini,
  RegraRecorrencia r,
  int periodo,
  int h,
  int mi,
) {
  switch (r.frequencia) {
    case FrequenciaRecorrencia.diaria:
      return [DateTime(ini.year, ini.month, ini.day + periodo, h, mi)];
    case FrequenciaRecorrencia.semanal:
      final segunda = _inicioPeriodo(ini, r, periodo);
      final dias = r.dias.isEmpty
          ? [ini.weekday]
          : (r.dias.map((d) => d.diaSemana).toSet().toList()..sort());
      return [
        for (final d in dias)
          DateTime(segunda.year, segunda.month, segunda.day + d - 1, h, mi),
      ];
    case FrequenciaRecorrencia.mensal:
      return _candidatasMensais(ini, r, periodo, h, mi);
    case FrequenciaRecorrencia.anual:
      final ano = ini.year + periodo;
      final d = DateTime(ano, ini.month, ini.day, h, mi);
      return d.month == ini.month ? [d] : const [];
  }
}

List<DateTime> _candidatasMensais(
  DateTime ini,
  RegraRecorrencia r,
  int periodo,
  int h,
  int mi,
) {
  final base = DateTime(ini.year, ini.month + periodo, 1);
  final ultimoDia = DateTime(base.year, base.month + 1, 0).day;
  final saida = <DateTime>[];

  if (r.diasDoMes.isNotEmpty) {
    for (final d in r.diasDoMes) {
      final dia = d < 0 ? ultimoDia + d + 1 : d;
      if (dia >= 1 && dia <= ultimoDia) {
        saida.add(DateTime(base.year, base.month, dia, h, mi));
      }
    }
  } else if (r.dias.isNotEmpty) {
    for (final d in r.dias) {
      final todos = <int>[
        for (var dia = 1; dia <= ultimoDia; dia++)
          if (DateTime(base.year, base.month, dia).weekday == d.diaSemana) dia,
      ];
      if (d.ordinal == null) {
        saida.addAll(
          todos.map((dia) => DateTime(base.year, base.month, dia, h, mi)),
        );
      } else {
        final idx = d.ordinal! > 0 ? d.ordinal! - 1 : todos.length + d.ordinal!;
        if (idx >= 0 && idx < todos.length) {
          saida.add(DateTime(base.year, base.month, todos[idx], h, mi));
        }
      }
    }
  } else if (ini.day <= ultimoDia) {
    saida.add(DateTime(base.year, base.month, ini.day, h, mi));
  }
  saida.sort();
  return saida;
}

DateTime? _ler(String? iso) =>
    iso == null ? null : DateTime.tryParse(iso)?.toLocal();

/// Dias (local) das ocorrências removidas da série. Data pura (AAAA-MM-DD)
/// vale como o dia; com horário/fuso é convertida para o horário local.
Set<DateTime> _diasDeExcecao(List<String> textos) {
  final dias = <DateTime>{};
  for (final t in textos) {
    final d = DateTime.tryParse(t);
    if (d == null) continue;
    final local = t.length <= 10 ? d : d.toLocal();
    dias.add(_dia(local));
  }
  return dias;
}

/// Expande [eventos] em ocorrencias que tocam [de, ate), ordenadas.
/// Eventos sem regra valida entram uma unica vez, como no painel.
List<Ocorrencia> expandirEventos(
  Iterable<EventModel> eventos,
  DateTime de,
  DateTime ate,
) {
  final saida = <Ocorrencia>[];
  for (final e in eventos) {
    final ini = _ler(e.startDate);
    if (ini == null) continue;
    var fim = _ler(e.endDate) ?? fimSemTermino(ini, diaTodo: e.diaTodo);
    if (fim.isBefore(ini)) fim = ini;
    final duracao = fim.difference(ini);
    final regra = RegraRecorrencia.tentarLer(e.recurrenceRule);

    if (regra == null) {
      if (_toca(ini, fim, de, ate)) {
        saida.add(Ocorrencia(evento: e, inicio: ini, fim: fim));
      }
      continue;
    }
    final inicios = gerarOcorrencias(
      inicio: ini,
      regra: regra,
      de: de.subtract(duracao),
      ate: ate,
    );
    final excecoes = _diasDeExcecao(e.recurrenceExceptionDates);
    for (final s in inicios) {
      if (excecoes.contains(_dia(s))) continue;
      saida.add(
        Ocorrencia(evento: e, inicio: s, fim: s.add(duracao), recorrente: true),
      );
    }
  }
  saida.sort((a, b) => a.inicio.compareTo(b.inicio));
  return saida;
}

bool _toca(DateTime ini, DateTime fim, DateTime de, DateTime ate) =>
    ini.isBefore(ate) && (fim.isAfter(de) || !ini.isBefore(de));

/// Agrupa por dia (meia-noite local). Ocorrencia de varios dias aparece em
/// cada dia que cobre (no maximo 62, por seguranca).
Map<DateTime, List<Ocorrencia>> agruparPorDia(Iterable<Ocorrencia> lista) {
  final mapa = <DateTime, List<Ocorrencia>>{};
  for (final o in lista) {
    var d = _dia(o.inicio);
    final ultimo =
        o.fim.isAfter(o.inicio) && o.fim.hour == 0 && o.fim.minute == 0
        ? _dia(o.fim.subtract(const Duration(minutes: 1)))
        : _dia(o.fim);
    for (var i = 0; i < 62 && !d.isAfter(ultimo); i++) {
      mapa.putIfAbsent(d, () => []).add(o);
      d = DateTime(d.year, d.month, d.day + 1);
    }
  }
  return mapa;
}
