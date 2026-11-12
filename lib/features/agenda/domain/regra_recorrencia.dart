/// Regra de recorrencia RFC 5545 (RRULE) — mesmo formato do painel.
///
/// O painel (`components/agenda/recurrence-picker.tsx`) grava, por exemplo:
///   FREQ=DAILY
///   FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261220T235959Z
///   FREQ=WEEKLY;INTERVAL=2;BYDAY=TU
///   FREQ=MONTHLY;COUNT=10
/// Ordem das partes: FREQ, INTERVAL (so' se > 1), BYDAY, UNTIL ou COUNT.
/// Esta classe tambem le regras vindas do Google (BYMONTHDAY, BYDAY com
/// ordinal como `1MO`), para que a agenda sincronizada seja expandida.
library;

enum FrequenciaRecorrencia { diaria, semanal, mensal, anual }

/// Dia da semana de uma regra. [diaSemana] segue `DateTime.weekday`
/// (1 = segunda ... 7 = domingo). [ordinal] so' existe em regras mensais
/// (1 = primeira, -1 = ultima).
class DiaRegra {
  const DiaRegra(this.diaSemana, [this.ordinal]);

  final int diaSemana;
  final int? ordinal;

  @override
  bool operator ==(Object other) =>
      other is DiaRegra &&
      other.diaSemana == diaSemana &&
      other.ordinal == ordinal;

  @override
  int get hashCode => Object.hash(diaSemana, ordinal);
}

const _codigosDia = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
const _nomesDia = [
  'segunda',
  'terça',
  'quarta',
  'quinta',
  'sexta',
  'sábado',
  'domingo',
];

/// Rotulos curtos para os botoes do seletor (ordem do painel: Seg..Dom).
const rotulosDiaSemanaCurtos = [
  'Seg',
  'Ter',
  'Qua',
  'Qui',
  'Sex',
  'Sáb',
  'Dom',
];

String codigoDiaSemana(int diaSemana) => _codigosDia[diaSemana - 1];

class RegraRecorrencia {
  const RegraRecorrencia({
    required this.frequencia,
    this.intervalo = 1,
    this.dias = const [],
    this.diasDoMes = const [],
    this.ate,
    this.quantidade,
  });

  final FrequenciaRecorrencia frequencia;
  final int intervalo;
  final List<DiaRegra> dias;
  final List<int> diasDoMes;

  /// Ultimo dia (inclusive) em que a regra gera ocorrencias.
  final DateTime? ate;
  final int? quantidade;

  /// Le uma string RRULE. Devolve nulo para vazio ou frequencia nao suportada
  /// (HOURLY, MINUTELY...) — o evento e' tratado como nao recorrente.
  static RegraRecorrencia? tentarLer(String? texto) {
    if (texto == null) return null;
    var s = texto.trim();
    if (s.isEmpty) return null;
    for (final linha in s.split('\n')) {
      if (linha.trim().toUpperCase().startsWith('RRULE:')) {
        s = linha.trim().substring(6);
        break;
      }
    }
    final partes = <String, String>{};
    for (final p in s.split(';')) {
      final i = p.indexOf('=');
      if (i <= 0) continue;
      partes[p.substring(0, i).trim().toUpperCase()] = p
          .substring(i + 1)
          .trim();
    }
    final freq = switch (partes['FREQ']?.toUpperCase()) {
      'DAILY' => FrequenciaRecorrencia.diaria,
      'WEEKLY' => FrequenciaRecorrencia.semanal,
      'MONTHLY' => FrequenciaRecorrencia.mensal,
      'YEARLY' => FrequenciaRecorrencia.anual,
      _ => null,
    };
    if (freq == null) return null;

    final intervalo = int.tryParse(partes['INTERVAL'] ?? '') ?? 1;
    final dias = <DiaRegra>[];
    for (final d in (partes['BYDAY'] ?? '').split(',')) {
      final m = RegExp(r'^([+-]?\d+)?([A-Za-z]{2})$').firstMatch(d.trim());
      if (m == null) continue;
      final idx = _codigosDia.indexOf(m.group(2)!.toUpperCase());
      if (idx < 0) continue;
      dias.add(DiaRegra(idx + 1, int.tryParse(m.group(1) ?? '')));
    }
    final diasMes = (partes['BYMONTHDAY'] ?? '')
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();

    return RegraRecorrencia(
      frequencia: freq,
      intervalo: intervalo < 1 ? 1 : intervalo,
      dias: dias,
      diasDoMes: diasMes,
      ate: _lerUntil(partes['UNTIL']),
      quantidade: int.tryParse(partes['COUNT'] ?? ''),
    );
  }

  /// UNTIL do painel e' sempre `yyyyMMddT235959Z` — a data escolhida, valendo
  /// o dia inteiro. Outros horarios (Google) sao UTC de verdade.
  static DateTime? _lerUntil(String? v) {
    if (v == null || v.length < 8) return null;
    final a = int.tryParse(v.substring(0, 4));
    final m = int.tryParse(v.substring(4, 6));
    final d = int.tryParse(v.substring(6, 8));
    if (a == null || m == null || d == null) return null;
    if (v.length >= 15 && v.endsWith('Z') && !v.contains('T235959')) {
      final h = int.tryParse(v.substring(9, 11)) ?? 0;
      final mi = int.tryParse(v.substring(11, 13)) ?? 0;
      final se = int.tryParse(v.substring(13, 15)) ?? 0;
      return DateTime.utc(a, m, d, h, mi, se).toLocal();
    }
    return DateTime(a, m, d, 23, 59, 59);
  }

  /// Gera a string no formato do painel.
  String paraRrule() {
    final partes = <String>[
      'FREQ=${switch (frequencia) {
        FrequenciaRecorrencia.diaria => 'DAILY',
        FrequenciaRecorrencia.semanal => 'WEEKLY',
        FrequenciaRecorrencia.mensal => 'MONTHLY',
        FrequenciaRecorrencia.anual => 'YEARLY',
      }}',
    ];
    if (intervalo > 1) partes.add('INTERVAL=$intervalo');
    if (dias.isNotEmpty) {
      partes.add(
        'BYDAY=${dias.map((d) => '${d.ordinal ?? ''}'
            '${codigoDiaSemana(d.diaSemana)}').join(',')}',
      );
    }
    if (diasDoMes.isNotEmpty) {
      partes.add('BYMONTHDAY=${diasDoMes.join(',')}');
    }
    if (ate != null) {
      partes.add('UNTIL=${_dataCompacta(ate!)}T235959Z');
    } else if (quantidade != null && quantidade! > 0) {
      partes.add('COUNT=$quantidade');
    }
    return partes.join(';');
  }

  /// Texto legivel, ex.: "Toda segunda e quarta até 20/12/2026".
  /// [inicio] completa regras sem dia explicito (semanal sem BYDAY, mensal).
  String resumo({DateTime? inicio}) {
    final base = switch (frequencia) {
      FrequenciaRecorrencia.diaria =>
        intervalo == 1 ? 'Todos os dias' : 'A cada $intervalo dias',
      FrequenciaRecorrencia.semanal => _resumoSemanal(inicio),
      FrequenciaRecorrencia.mensal => _resumoMensal(inicio),
      FrequenciaRecorrencia.anual =>
        intervalo == 1 ? 'Todo ano' : 'A cada $intervalo anos',
    };
    if (ate != null) return '$base até ${_dataBr(ate!)}';
    if (quantidade != null && quantidade! > 0) {
      return '$base, $quantidade ${quantidade == 1 ? 'vez' : 'vezes'}';
    }
    return base;
  }

  String _resumoSemanal(DateTime? inicio) {
    var dias = this.dias.map((d) => d.diaSemana).toSet().toList()..sort();
    if (dias.isEmpty && inicio != null) dias = [inicio.weekday];
    final lista = _juntar(dias.map((d) => _nomesDia[d - 1]).toList());
    if (intervalo == 1) {
      if (dias.isEmpty) return 'Toda semana';
      final feminino = dias.first <= 5;
      return '${feminino ? 'Toda' : 'Todo'} $lista';
    }
    return dias.isEmpty
        ? 'A cada $intervalo semanas'
        : 'A cada $intervalo semanas ($lista)';
  }

  String _resumoMensal(DateTime? inicio) {
    final cabeca = intervalo == 1 ? 'Todo mês' : 'A cada $intervalo meses';
    if (diasDoMes.isNotEmpty) {
      return '$cabeca, dia ${diasDoMes.join(', ')}';
    }
    if (dias.isNotEmpty) {
      final d = dias.first;
      final nome = _nomesDia[d.diaSemana - 1];
      if (d.ordinal == null) return '$cabeca, toda $nome';
      final ord = d.ordinal == -1 ? 'última' : '${d.ordinal}ª';
      return '$cabeca, $ord $nome';
    }
    return inicio != null ? '$cabeca, dia ${inicio.day}' : cabeca;
  }

  static String _juntar(List<String> nomes) {
    if (nomes.length <= 1) return nomes.join();
    return '${nomes.sublist(0, nomes.length - 1).join(', ')} e ${nomes.last}';
  }

  static String _dataCompacta(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}'
      '${d.month.toString().padLeft(2, '0')}'
      '${d.day.toString().padLeft(2, '0')}';

  static String _dataBr(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}
