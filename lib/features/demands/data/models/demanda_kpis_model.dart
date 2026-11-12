// Modelos do Painel de Demandas (GET /api/mobile/demandas/kpis).

int _n(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

double _d(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _l(dynamic v) => v is List
    ? v
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from)
          .toList()
    : const [];

/// Período aceito pela API.
enum PeriodoKpis {
  d30('30d', '30 dias'),
  d90('90d', '90 dias'),
  ano('ano', 'Ano');

  const PeriodoKpis(this.valor, this.rotulo);
  final String valor;
  final String rotulo;
}

class KpiGrupo {
  final int? id;
  final String nome;
  final int abertas;
  final int atrasadas;
  final int concluidas;

  const KpiGrupo({
    this.id,
    required this.nome,
    this.abertas = 0,
    this.atrasadas = 0,
    this.concluidas = 0,
  });

  factory KpiGrupo.fromJson(Map<String, dynamic> j) => KpiGrupo(
    id: j['id'] == null ? null : _n(j['id']),
    nome: j['nome']?.toString() ?? '—',
    abertas: _n(j['abertas']),
    atrasadas: _n(j['atrasadas']),
    concluidas: _n(j['concluidas']),
  );
}

class KpiBairro {
  final String bairro;
  final int total;
  final int abertas;

  const KpiBairro({required this.bairro, this.total = 0, this.abertas = 0});

  factory KpiBairro.fromJson(Map<String, dynamic> j) => KpiBairro(
    bairro: j['bairro']?.toString() ?? 'Não informado',
    total: _n(j['total']),
    abertas: _n(j['abertas']),
  );
}

class KpiSemana {
  final String semana; // YYYY-MM-DD (segunda-feira)
  final int criadas;
  final int concluidas;

  const KpiSemana({
    required this.semana,
    this.criadas = 0,
    this.concluidas = 0,
  });

  /// "dd/MM" da semana.
  String get rotulo {
    final p = semana.length >= 10
        ? semana.substring(0, 10).split('-')
        : <String>[];
    return p.length == 3 ? '${p[2]}/${p[1]}' : semana;
  }

  factory KpiSemana.fromJson(Map<String, dynamic> j) => KpiSemana(
    semana: j['semana']?.toString() ?? '',
    criadas: _n(j['criadas']),
    concluidas: _n(j['concluidas']),
  );
}

class DemandaKpis {
  final int abertas;
  final int atrasadas;
  final int concluidasPeriodo;
  final double tempoMedioDias;
  final Map<String, int> porStatus;
  final Map<String, int> porPrioridade;
  final List<KpiGrupo> porResponsavel;
  final List<KpiGrupo> porOrgao;
  final List<KpiBairro> porBairro;
  final List<KpiSemana> evolucao;

  const DemandaKpis({
    this.abertas = 0,
    this.atrasadas = 0,
    this.concluidasPeriodo = 0,
    this.tempoMedioDias = 0,
    this.porStatus = const {},
    this.porPrioridade = const {},
    this.porResponsavel = const [],
    this.porOrgao = const [],
    this.porBairro = const [],
    this.evolucao = const [],
  });

  factory DemandaKpis.fromJson(Map<String, dynamic> j) => DemandaKpis(
    abertas: _n(j['abertas']),
    atrasadas: _n(j['atrasadas']),
    concluidasPeriodo: _n(j['concluidasPeriodo']),
    tempoMedioDias: _d(j['tempoMedioDias']),
    porStatus: {for (final e in _m(j['porStatus']).entries) e.key: _n(e.value)},
    porPrioridade: {
      for (final e in _m(j['porPrioridade']).entries) e.key: _n(e.value),
    },
    porResponsavel: _l(j['porResponsavel']).map(KpiGrupo.fromJson).toList(),
    porOrgao: _l(j['porOrgao']).map(KpiGrupo.fromJson).toList(),
    porBairro: _l(j['porBairro']).map(KpiBairro.fromJson).toList(),
    evolucao: _l(j['evolucao']).map(KpiSemana.fromJson).toList(),
  );
}
