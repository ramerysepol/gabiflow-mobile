import 'comparativo_json.dart';

/// Identificação resumida de um candidato no comparativo.
class CandidatoResumoModel {
  final String sequencial;
  final String nomeUrna;
  final String partido;
  final String numero;
  final String cargo;

  const CandidatoResumoModel({
    required this.sequencial,
    required this.nomeUrna,
    required this.partido,
    required this.numero,
    required this.cargo,
  });

  factory CandidatoResumoModel.fromJson(Map<String, dynamic> j) =>
      CandidatoResumoModel(
        sequencial: j['sequencial']?.toString() ?? '',
        nomeUrna: j['nomeUrna']?.toString() ?? j['nome_urna']?.toString() ?? '',
        partido: j['partido']?.toString() ?? '',
        numero: j['numero']?.toString() ?? '',
        cargo: j['cargo']?.toString() ?? '',
      );
}

/// Linha de bairro (ou bairro dentro de uma zona) com votos de 2 a 4 candidatos.
class BairroComparativoItem {
  final String bairro;

  /// Votos por candidato, na ordem de `candidatos.todos` (A, B, C, D).
  final List<int> votos;
  final int secoes;

  const BairroComparativoItem({
    required this.bairro,
    required this.votos,
    required this.secoes,
  });

  int get votosA => votos.isNotEmpty ? votos[0] : 0;
  int get votosB => votos.length > 1 ? votos[1] : 0;
  int get diferenca => votosA - votosB;

  factory BairroComparativoItem.fromJson(Map<String, dynamic> j) =>
      BairroComparativoItem(
        bairro: j['bairro']?.toString() ?? '',
        votos: jsonIntList(j['votos'], [
          jsonInt(j['votosA']),
          jsonInt(j['votosB']),
        ]),
        secoes: jsonInt(j['secoes']),
      );
}

/// Lê `candidatos.todos` (2 a 4); se ausente, cai para [a, b].
List<CandidatoResumoModel> lerCandidatos(Map<String, dynamic> c) {
  final todos = c['todos'];
  if (todos is List && todos.length >= 2) {
    return todos.map((e) => CandidatoResumoModel.fromJson(jsonMap(e))).toList();
  }
  return [
    CandidatoResumoModel.fromJson(jsonMap(c['a'])),
    CandidatoResumoModel.fromJson(jsonMap(c['b'])),
  ];
}

class BairrosComparativoModel {
  final List<CandidatoResumoModel> candidatos;
  final List<BairroComparativoItem> bairros;
  final List<int> totalVotos;
  final int totalBairros;
  final int totalSecoes;

  const BairrosComparativoModel({
    required this.candidatos,
    required this.bairros,
    required this.totalVotos,
    required this.totalBairros,
    required this.totalSecoes,
  });

  CandidatoResumoModel get a => candidatos[0];
  CandidatoResumoModel get b => candidatos[1];
  int get totalVotosA => totalVotos[0];
  int get totalVotosB => totalVotos[1];

  factory BairrosComparativoModel.fromJson(Map<String, dynamic> j) {
    final cands = lerCandidatos(jsonMap(j['candidatos']));
    final t = jsonMap(j['totais']);
    return BairrosComparativoModel(
      candidatos: cands,
      bairros: (j['bairros'] as List? ?? [])
          .map((e) => BairroComparativoItem.fromJson(jsonMap(e)))
          .toList(),
      totalVotos: jsonIntList(t['votos'], [
        jsonInt(t['votosA']),
        jsonInt(t['votosB']),
      ]),
      totalBairros: jsonInt(t['bairros']),
      totalSecoes: jsonInt(t['secoes']),
    );
  }
}

class SecaoComparativoItem {
  final String zona;
  final String secao;
  final String local;
  final String endereco;
  final int votosA;
  final int votosB;

  const SecaoComparativoItem({
    required this.zona,
    required this.secao,
    required this.local,
    required this.endereco,
    required this.votosA,
    required this.votosB,
  });

  int get diferenca => votosA - votosB;

  factory SecaoComparativoItem.fromJson(Map<String, dynamic> j) =>
      SecaoComparativoItem(
        zona: j['zona']?.toString() ?? '',
        secao: j['secao']?.toString() ?? '',
        local: j['local']?.toString() ?? '',
        endereco: j['endereco']?.toString() ?? '',
        votosA: jsonInt(j['votosA']),
        votosB: jsonInt(j['votosB']),
      );
}

class SecoesComparativoModel {
  final CandidatoResumoModel a;
  final CandidatoResumoModel b;
  final List<SecaoComparativoItem> secoes;
  final int totalVotosA;
  final int totalVotosB;
  final int totalSecoes;
  final int secoesComAmbos;
  final int secoesSoA;
  final int secoesSoB;
  final int secoesSemNenhum;

  const SecoesComparativoModel({
    required this.a,
    required this.b,
    required this.secoes,
    required this.totalVotosA,
    required this.totalVotosB,
    required this.totalSecoes,
    required this.secoesComAmbos,
    required this.secoesSoA,
    required this.secoesSoB,
    required this.secoesSemNenhum,
  });

  factory SecoesComparativoModel.fromJson(Map<String, dynamic> j) {
    final c = jsonMap(j['candidatos']);
    final t = jsonMap(j['totais']);
    return SecoesComparativoModel(
      a: CandidatoResumoModel.fromJson(jsonMap(c['a'])),
      b: CandidatoResumoModel.fromJson(jsonMap(c['b'])),
      secoes: (j['secoes'] as List? ?? [])
          .map((e) => SecaoComparativoItem.fromJson(jsonMap(e)))
          .toList(),
      totalVotosA: jsonInt(t['votosA']),
      totalVotosB: jsonInt(t['votosB']),
      totalSecoes: jsonInt(t['secoes']),
      secoesComAmbos: jsonInt(t['secoesComAmbos']),
      secoesSoA: jsonInt(t['secoesSoA']),
      secoesSoB: jsonInt(t['secoesSoB']),
      secoesSemNenhum: jsonInt(t['secoesSemNenhum']),
    );
  }
}
