/// Estado do seletor de recorrencia do formulario — espelha o
/// `RecurrencePicker` do painel (presets, dias, termino) e produz a mesma
/// string RRULE.
library;

import 'regra_recorrencia.dart';

enum PresetRecorrencia {
  nenhuma('Não repete'),
  diaria('Diariamente'),
  semanal('Semanalmente'),
  mensal('Mensalmente'),
  anual('Anualmente'),
  personalizada('Personalizado');

  const PresetRecorrencia(this.rotulo);
  final String rotulo;
}

enum FimRecorrencia {
  nunca('Nunca'),
  data('Em uma data'),
  quantidade('Após N ocorrências');

  const FimRecorrencia(this.rotulo);
  final String rotulo;
}

class ConfigRecorrencia {
  const ConfigRecorrencia({
    this.preset = PresetRecorrencia.nenhuma,
    this.intervalo = 1,
    this.dias = const {},
    this.fim = FimRecorrencia.nunca,
    this.ate,
    this.quantidade = 10,
    this.regraOriginal,
  });

  /// RRULE gravada que o seletor NÃO sabe representar (mensal/anual com dia
  /// do mês ou da semana, intervalo em regra diária/mensal/anual...). Fica
  /// somente leitura e é devolvida intacta por [paraRrule]; só some quando a
  /// pessoa escolhe "Substituir por…".
  final String? regraOriginal;

  bool get somenteLeitura => regraOriginal != null;

  final PresetRecorrencia preset;

  /// Em semanas, so' editavel no preset "Personalizado" (igual ao painel).
  final int intervalo;

  /// `DateTime.weekday` (1 = segunda ... 7 = domingo).
  final Set<int> dias;
  final FimRecorrencia fim;
  final DateTime? ate;
  final int quantidade;

  bool get repete => preset != PresetRecorrencia.nenhuma;

  bool get mostraDias =>
      preset == PresetRecorrencia.semanal ||
      preset == PresetRecorrencia.personalizada;

  ConfigRecorrencia copyWith({
    PresetRecorrencia? preset,
    int? intervalo,
    Set<int>? dias,
    FimRecorrencia? fim,
    DateTime? ate,
    bool limparAte = false,
    int? quantidade,
  }) => ConfigRecorrencia(
    regraOriginal: regraOriginal,
    preset: preset ?? this.preset,
    intervalo: intervalo ?? this.intervalo,
    dias: dias ?? this.dias,
    fim: fim ?? this.fim,
    ate: limparAte ? null : (ate ?? this.ate),
    quantidade: quantidade ?? this.quantidade,
  );

  /// Hidrata a partir de uma RRULE gravada (mesma deteccao do painel).
  factory ConfigRecorrencia.deRrule(String? rrule) {
    final regra = RegraRecorrencia.tentarLer(rrule);
    if (regra == null) return const ConfigRecorrencia();

    final fim = regra.ate != null
        ? FimRecorrencia.data
        : (regra.quantidade != null
              ? FimRecorrencia.quantidade
              : FimRecorrencia.nunca);

    if (!regraRepresentavel(regra)) {
      return ConfigRecorrencia(
        preset: PresetRecorrencia.personalizada,
        intervalo: regra.intervalo,
        fim: fim,
        ate: regra.ate,
        quantidade: regra.quantidade ?? 10,
        regraOriginal: rrule!.trim(),
      );
    }

    final preset = switch (regra.frequencia) {
      FrequenciaRecorrencia.diaria => PresetRecorrencia.diaria,
      FrequenciaRecorrencia.semanal =>
        regra.intervalo != 1 || regra.dias.isNotEmpty
            ? PresetRecorrencia.personalizada
            : PresetRecorrencia.semanal,
      FrequenciaRecorrencia.mensal => PresetRecorrencia.mensal,
      FrequenciaRecorrencia.anual => PresetRecorrencia.anual,
    };

    return ConfigRecorrencia(
      preset: preset,
      intervalo: regra.intervalo,
      dias: regra.dias.map((d) => d.diaSemana).toSet(),
      fim: fim,
      ate: regra.ate,
      quantidade: regra.quantidade ?? 10,
    );
  }

  /// RRULE no formato do painel, ou nulo quando nao repete.
  String? paraRrule() {
    if (!repete) return null;
    if (regraOriginal != null) return regraOriginal;
    final freq = switch (preset) {
      PresetRecorrencia.diaria => FrequenciaRecorrencia.diaria,
      PresetRecorrencia.mensal => FrequenciaRecorrencia.mensal,
      PresetRecorrencia.anual => FrequenciaRecorrencia.anual,
      _ => FrequenciaRecorrencia.semanal,
    };
    final dias = mostraDias ? (this.dias.toList()..sort()) : <int>[];
    return RegraRecorrencia(
      frequencia: freq,
      intervalo: intervalo < 1 ? 1 : intervalo,
      dias: dias.map(DiaRegra.new).toList(),
      ate: fim == FimRecorrencia.data ? ate : null,
      quantidade: fim == FimRecorrencia.quantidade && quantidade > 0
          ? quantidade
          : null,
    ).paraRrule();
  }
}

/// O seletor só monta: diária/mensal/anual simples (intervalo 1, sem dias) e
/// semanal (com ou sem intervalo, dias da semana sem ordinal). Qualquer outra
/// regra (ex.: MONTHLY;BYDAY=1MO, YEARLY;INTERVAL=2, DAILY;INTERVAL=3) seria
/// reescrita como semanal ao editar, então fica somente leitura.
bool regraRepresentavel(RegraRecorrencia r) {
  if (r.diasDoMes.isNotEmpty) return false;
  if (r.frequencia == FrequenciaRecorrencia.semanal) {
    return r.dias.every((d) => d.ordinal == null);
  }
  return r.intervalo == 1 && r.dias.isEmpty;
}
