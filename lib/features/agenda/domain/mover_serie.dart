/// Ajuste da regra de repetição ao mover uma série recorrente. Lógica pura.
library;

import 'regra_recorrencia.dart';

class PlanoMoverSerie {
  const PlanoMoverSerie.livre([this.novaRegra]) : bloqueio = null;
  const PlanoMoverSerie.bloqueado(this.bloqueio) : novaRegra = null;

  /// Mensagem quando não dá para mover a série por aqui.
  final String? bloqueio;

  /// RRULE reescrita (dia da semana novo); nula = não mexer na regra.
  final String? novaRegra;

  bool get permitido => bloqueio == null;
}

/// [rrule] é a regra gravada e [novoInicioOcorrencia] a data/hora escolhida
/// para a ocorrência movida. Sem regra, ou regra sem dia fixo (diária,
/// semanal sem BYDAY, mensal/anual pelo dia da data), só o início anda.
/// Semanal com um único BYDAY: o dia da semana passa ao da nova data.
/// Vários dias, ordinais (1MO) ou BYMONTHDAY: bloqueia, pois deslocar só o
/// início não move a série e reescrevê-la exige o editor completo.
PlanoMoverSerie planejarMoverSerie(
  String? rrule,
  DateTime novoInicioOcorrencia,
) {
  final regra = RegraRecorrencia.tentarLer(rrule);
  if (regra == null) return const PlanoMoverSerie.livre();
  final semDiaFixo = regra.dias.isEmpty && regra.diasDoMes.isEmpty;
  if (semDiaFixo) return const PlanoMoverSerie.livre();

  final umDiaSemanal =
      regra.frequencia == FrequenciaRecorrencia.semanal &&
      regra.diasDoMes.isEmpty &&
      regra.dias.length == 1 &&
      regra.dias.first.ordinal == null;
  if (!umDiaSemanal) {
    return const PlanoMoverSerie.bloqueado(
      'Esta série repete em vários dias ou em dias específicos do mês. '
      'Use "Editar" para ajustar a repetição.',
    );
  }
  final nova = RegraRecorrencia(
    frequencia: regra.frequencia,
    intervalo: regra.intervalo,
    dias: [DiaRegra(novoInicioOcorrencia.weekday)],
    ate: regra.ate,
    quantidade: regra.quantidade,
  );
  return PlanoMoverSerie.livre(nova.paraRrule());
}
