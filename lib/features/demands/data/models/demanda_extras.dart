/// Models auxiliares: sugestão da IA, opções e configuração.
library;

import 'demanda_model.dart';
import 'opcao_cadastro_model.dart';

export 'demanda_filtros.dart';

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String? _s(dynamic v) {
  final s = v?.toString();
  return (s == null || s.isEmpty) ? null : s;
}

class DemandaSugestaoIa {
  final String titulo;
  final String resumo;
  final String area;
  final String prioridade;
  final String? canal;
  final DemandaOrgao? orgaoSugerido;
  final DemandaSaude? saude;
  final List<String> tags;

  const DemandaSugestaoIa({
    required this.titulo,
    required this.resumo,
    required this.area,
    required this.prioridade,
    this.canal,
    this.orgaoSugerido,
    this.saude,
    this.tags = const [],
  });

  factory DemandaSugestaoIa.fromJson(Map<String, dynamic> j) =>
      DemandaSugestaoIa(
        titulo: _s(j['titulo']) ?? '',
        resumo: _s(j['resumo']) ?? '',
        area: _s(j['area']) ?? 'geral',
        prioridade: _s(j['prioridade']) ?? 'media',
        canal: _s(j['canal']),
        orgaoSugerido: j['orgaoSugerido'] is Map
            ? DemandaOrgao.fromJson(_m(j['orgaoSugerido']))
            : null,
        saude: j['saude'] is Map ? DemandaSaude.fromJson(_m(j['saude'])) : null,
        tags: j['tags'] is List
            ? (j['tags'] as List).map((e) => e.toString()).toList()
            : const [],
      );
}

/// Tipo de unidade de saúde: `valor` vai para a API, `label` para a tela.
class UnidadeSaudeOpcao {
  final String valor;
  final String label;
  const UnidadeSaudeOpcao(this.valor, this.label);
}

class DemandaOpcoes {
  final List<UnidadeSaudeOpcao> unidadesSaude;
  final List<DemandaOrgao> orgaos;
  final List<String> especialidades;
  final List<DemandaPessoa> responsaveis;
  final List<String> bairros;

  /// Catálogo com id (edição de especialidade). Nulo = servidor antigo, que
  /// não o envia: a edição fica indisponível.
  final List<EspecialidadeCatalogo>? especialidadesCatalogo;

  const DemandaOpcoes({
    this.orgaos = const [],
    this.especialidades = const [],
    this.responsaveis = const [],
    this.bairros = const [],
    this.unidadesSaude = const [],
    this.especialidadesCatalogo,
  });

  DemandaOpcoes copyWith({
    List<DemandaOrgao>? orgaos,
    List<String>? especialidades,
    List<DemandaPessoa>? responsaveis,
    List<EspecialidadeCatalogo>? Function()? especialidadesCatalogo,
  }) => DemandaOpcoes(
    orgaos: orgaos ?? this.orgaos,
    especialidades: especialidades ?? this.especialidades,
    responsaveis: responsaveis ?? this.responsaveis,
    bairros: bairros,
    unidadesSaude: unidadesSaude,
    especialidadesCatalogo: especialidadesCatalogo != null
        ? especialidadesCatalogo()
        : this.especialidadesCatalogo,
  );

  factory DemandaOpcoes.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> l(dynamic v) => v is List
        ? v.whereType<Map<dynamic, dynamic>>().map(_m).toList()
        : const [];
    return DemandaOpcoes(
      orgaos: l(j['orgaos']).map(DemandaOrgao.fromJson).toList(),
      especialidades: j['especialidades'] is List
          ? (j['especialidades'] as List).map((e) => e.toString()).toList()
          : const [],
      responsaveis: l(j['responsaveis']).map(DemandaPessoa.fromJson).toList(),
      especialidadesCatalogo: j['especialidadesCatalogo'] is List
          ? (j['especialidadesCatalogo'] as List)
                .map(EspecialidadeCatalogo.tentar)
                .whereType<EspecialidadeCatalogo>()
                .toList()
          : null,
      bairros: j['bairros'] is List
          ? (j['bairros'] as List).map((e) => e.toString()).toList()
          : const [],
      unidadesSaude: l(j['unidadesSaude'])
          .where((u) => _s(u['valor']) != null)
          .map(
            (u) => UnidadeSaudeOpcao(
              _s(u['valor'])!,
              _s(u['label']) ?? _s(u['valor'])!,
            ),
          )
          .toList(),
    );
  }
}

/// Prazos (SLA) em dias, vindos de `demanda_config`. Aceita snake_case ou
/// camelCase (o contrato só diz "config").
class DemandaConfig {
  final Map<String, int> slaDias;
  final Map<String, int> slaSaudeDias;

  const DemandaConfig({
    this.slaDias = const {'baixa': 30, 'media': 15, 'alta': 7, 'urgente': 2},
    this.slaSaudeDias = const {'eletiva': 20, 'prioritaria': 7, 'urgente': 1},
  });

  factory DemandaConfig.fromJson(Map<String, dynamic> j) {
    Map<String, int> mi(dynamic v, Map<String, int> padrao) {
      final m = _m(v);
      if (m.isEmpty) return padrao;
      return {
        for (final e in m.entries)
          e.key: (e.value is num)
              ? (e.value as num).toInt()
              : int.tryParse('${e.value}') ?? 0,
      };
    }

    const d = DemandaConfig();
    return DemandaConfig(
      slaDias: mi(j['sla_dias'] ?? j['slaDias'], d.slaDias),
      slaSaudeDias: mi(
        j['sla_saude_dias'] ?? j['slaSaudeDias'],
        d.slaSaudeDias,
      ),
    );
  }

  /// Dias de prazo para a combinação área/prioridade/urgência.
  int diasPara({
    required String area,
    required String prioridade,
    required String urgenciaClinica,
  }) => area == 'saude'
      ? (slaSaudeDias[urgenciaClinica] ?? 20)
      : (slaDias[prioridade] ?? 15);
}
