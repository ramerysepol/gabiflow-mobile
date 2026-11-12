/// Modelos do endpoint /api/mobile/eleitoral/coligacoes/hierarquia.
library;

int _int(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

double _dbl(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

String? _strOuNulo(dynamic v) {
  final s = v?.toString();
  return (s == null || s.isEmpty) ? null : s;
}

Map<String, dynamic> _mapa(dynamic v) =>
    v is Map<dynamic, dynamic> ? v.cast<String, dynamic>() : const {};

Iterable<Map<String, dynamic>> _lista(dynamic v) => (v as List? ?? const [])
    .whereType<Map<dynamic, dynamic>>()
    .map((e) => e.cast<String, dynamic>());

class CandidatoColigacao {
  final String sequencial;
  final String numero;
  final String nomeUrna;
  final String nome;
  final String siglaPartido;
  final int votos;
  final String resultado;
  final bool foiEleito;
  final bool ehSuplente;

  const CandidatoColigacao({
    required this.sequencial,
    required this.numero,
    required this.nomeUrna,
    required this.nome,
    required this.siglaPartido,
    required this.votos,
    required this.resultado,
    required this.foiEleito,
    required this.ehSuplente,
  });

  factory CandidatoColigacao.fromJson(Map<String, dynamic> j) =>
      CandidatoColigacao(
        sequencial: j['sequencial']?.toString() ?? '',
        numero: j['numero_candidato']?.toString() ?? '',
        nomeUrna: j['nome_urna_candidato'] as String? ?? '',
        nome: j['nome_candidato'] as String? ?? '',
        siglaPartido: j['sigla_partido'] as String? ?? '',
        votos: _int(j['votos_nominais']),
        resultado: j['resultado'] as String? ?? '',
        foiEleito: j['foi_eleito'] == true,
        ehSuplente: j['eh_suplente'] == true,
      );

  String get nomeExibicao => nomeUrna.isNotEmpty ? nomeUrna : nome;
}

class VotoLegendaPartido {
  final String sigla;
  final String? nomePartido;
  final int votos;

  const VotoLegendaPartido({
    required this.sigla,
    this.nomePartido,
    required this.votos,
  });

  factory VotoLegendaPartido.fromJson(Map<String, dynamic> j) =>
      VotoLegendaPartido(
        sigla: j['sigla'] as String? ?? '',
        nomePartido: _strOuNulo(j['nome_partido']),
        votos: _int(j['votos_legenda']),
      );
}

class MetricasColigacao {
  final int candidatos;
  final int eleitos;
  final int votosNominais;
  final int votosLegenda;
  final int votosTotal;
  final double taxaEleicao;

  const MetricasColigacao({
    required this.candidatos,
    required this.eleitos,
    required this.votosNominais,
    required this.votosLegenda,
    required this.votosTotal,
    required this.taxaEleicao,
  });

  factory MetricasColigacao.fromJson(Map<String, dynamic> j) =>
      MetricasColigacao(
        candidatos: _int(j['total_candidatos']),
        eleitos: _int(j['total_eleitos']),
        votosNominais: _int(j['total_votos_nominais']),
        votosLegenda: _int(j['total_votos_legenda']),
        votosTotal: _int(j['total_votos_geral']),
        taxaEleicao: _dbl(j['taxa_eleicao']),
      );
}

/// Federação ou partido isolado dentro de uma coligação majoritária.
class SubcoligacaoModel {
  final String sequencial;
  final String nome;
  final String? composicao;
  final bool ehFederacao;
  final MetricasColigacao metricas;
  final List<CandidatoColigacao> candidatos;
  final List<VotoLegendaPartido> votosLegenda;

  const SubcoligacaoModel({
    required this.sequencial,
    required this.nome,
    this.composicao,
    required this.ehFederacao,
    required this.metricas,
    required this.candidatos,
    required this.votosLegenda,
  });

  factory SubcoligacaoModel.fromJson(Map<String, dynamic> j) =>
      SubcoligacaoModel(
        sequencial: j['sequencial']?.toString() ?? '',
        nome: j['nome'] as String? ?? '',
        composicao: _strOuNulo(j['composicao']),
        ehFederacao: j['eh_federacao'] == true,
        metricas: MetricasColigacao.fromJson(_mapa(j['metricas'])),
        candidatos: _lista(
          j['candidatos'],
        ).map(CandidatoColigacao.fromJson).toList(),
        votosLegenda: _lista(
          j['votos_legenda'],
        ).map(VotoLegendaPartido.fromJson).toList(),
      );
}

class ColigacaoMajoritariaModel {
  final String sequencial;
  final String nome;
  final String? composicao;
  final List<SubcoligacaoModel> subcoligacoes;
  final int candidatos;
  final int eleitos;
  final int votos;

  const ColigacaoMajoritariaModel({
    required this.sequencial,
    required this.nome,
    this.composicao,
    required this.subcoligacoes,
    required this.candidatos,
    required this.eleitos,
    required this.votos,
  });

  factory ColigacaoMajoritariaModel.fromJson(Map<String, dynamic> j) {
    final m = _mapa(j['coligacao_majoritaria']);
    final c = _mapa(j['metricas_consolidadas']);
    return ColigacaoMajoritariaModel(
      sequencial: m['sequencial']?.toString() ?? '',
      nome: m['nome'] as String? ?? '',
      composicao: _strOuNulo(m['composicao']),
      subcoligacoes: _lista(
        j['subcoligacoes'],
      ).map(SubcoligacaoModel.fromJson).toList(),
      candidatos: _int(c['total_candidatos_proporcionais']),
      eleitos: _int(c['total_eleitos_proporcionais']),
      votos: _int(c['total_votos_proporcionais']),
    );
  }

  bool get ehOutros => sequencial == 'OUTROS';
}

class ResumoColigacoes {
  final int coligacoes;
  final int federacoes;
  final int partidosIsolados;
  final int candidatos;
  final int eleitos;
  final int votosNominais;
  final int votosLegenda;
  final int votos;

  const ResumoColigacoes({
    this.coligacoes = 0,
    this.federacoes = 0,
    this.partidosIsolados = 0,
    this.candidatos = 0,
    this.eleitos = 0,
    this.votosNominais = 0,
    this.votosLegenda = 0,
    this.votos = 0,
  });

  factory ResumoColigacoes.fromJson(Map<String, dynamic> j) => ResumoColigacoes(
    coligacoes: _int(j['total_coligacoes_majoritarias']),
    federacoes: _int(j['total_federacoes']),
    partidosIsolados: _int(j['total_partidos_isolados']),
    candidatos: _int(j['total_candidatos']),
    eleitos: _int(j['total_eleitos']),
    votosNominais: _int(j['total_votos_nominais']),
    votosLegenda: _int(j['total_votos_legenda']),
    votos: _int(j['total_votos']),
  );
}

class HierarquiaColigacoesModel {
  final String? nomeMunicipio;
  final List<ColigacaoMajoritariaModel> coligacoes;
  final ResumoColigacoes resumo;

  const HierarquiaColigacoesModel({
    this.nomeMunicipio,
    required this.coligacoes,
    required this.resumo,
  });

  factory HierarquiaColigacoesModel.fromJson(Map<String, dynamic> j) =>
      HierarquiaColigacoesModel(
        nomeMunicipio: _strOuNulo(_mapa(j['filtros'])['nome_municipio']),
        coligacoes: _lista(
          j['hierarquia'],
        ).map(ColigacaoMajoritariaModel.fromJson).toList(),
        resumo: ResumoColigacoes.fromJson(_mapa(j['resumo'])),
      );
}
