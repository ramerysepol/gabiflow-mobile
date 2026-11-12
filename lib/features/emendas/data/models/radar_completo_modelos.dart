// Radar territorial completo (GET /emendas/radar sem `semIa`).

import 'leitura.dart';

class LinhaRadar {
  final String chave;
  final String nome;
  final int votos;
  final double pctVotos;
  final double destinado;
  final int qtdDestinacoes;
  final List<String> areas;
  final double? reaisPorVoto;
  final int demandasAbertas;
  final int demandasSaude;
  final int demandasSemEmenda;
  final int rankVotos;

  const LinhaRadar({
    required this.chave,
    required this.nome,
    required this.votos,
    required this.pctVotos,
    required this.destinado,
    required this.qtdDestinacoes,
    required this.areas,
    this.reaisPorVoto,
    required this.demandasAbertas,
    required this.demandasSaude,
    required this.demandasSemEmenda,
    required this.rankVotos,
  });

  factory LinhaRadar.fromJson(Map<String, dynamic> j) => LinhaRadar(
    chave: txt(j['chave']),
    nome: txt(j['nome']),
    votos: inteiro(j['votos']),
    pctVotos: numD(j['pctVotos']),
    destinado: numD(j['destinado']),
    qtdDestinacoes: inteiro(j['qtdDestinacoes']),
    areas: listaTextos(j['areas']),
    reaisPorVoto: j['reaisPorVoto'] == null ? null : numD(j['reaisPorVoto']),
    demandasAbertas: inteiro(j['demandasAbertas']),
    demandasSaude: inteiro(j['demandasSaude']),
    demandasSemEmenda: inteiro(j['demandasSemEmenda']),
    rankVotos: inteiro(j['rankVotos']),
  );
}

class AlertaRadarCompleto {
  final String tipo;
  final String chave;
  final String titulo;
  final String detalhe;
  final String? sugestao;
  const AlertaRadarCompleto({
    required this.tipo,
    required this.chave,
    required this.titulo,
    required this.detalhe,
    this.sugestao,
  });

  factory AlertaRadarCompleto.fromJson(Map<String, dynamic> j) =>
      AlertaRadarCompleto(
        tipo: txt(j['tipo']),
        chave: txt(j['chave']),
        titulo: txt(j['titulo']),
        detalhe: txt(j['detalhe']),
        sugestao: txtN(j['sugestao']),
      );
}

class ResumoRadar {
  final int locais;
  final int votosTotal;
  final double destinadoTotal;
  final int demandasAbertas;
  final int demandasNaoLocalizadas;
  const ResumoRadar({
    this.locais = 0,
    this.votosTotal = 0,
    this.destinadoTotal = 0,
    this.demandasAbertas = 0,
    this.demandasNaoLocalizadas = 0,
  });

  factory ResumoRadar.fromJson(Map<String, dynamic>? j) => ResumoRadar(
    locais: inteiro(j?['locais']),
    votosTotal: inteiro(j?['votosTotal']),
    destinadoTotal: numD(j?['destinadoTotal']),
    demandasAbertas: inteiro(j?['demandasAbertas']),
    demandasNaoLocalizadas: inteiro(j?['demandasNaoLocalizadas']),
  );
}

class RadarCompleto {
  /// 'municipios' ou 'bairros'.
  final String escopo;
  final int? anoEleicao;
  final String? uf;
  final String? municipioNome;
  final List<LinhaRadar> linhas;
  final List<AlertaRadarCompleto> alertas;
  final ResumoRadar resumo;
  final List<String> avisos;

  const RadarCompleto({
    this.escopo = 'municipios',
    this.anoEleicao,
    this.uf,
    this.municipioNome,
    this.linhas = const [],
    this.alertas = const [],
    this.resumo = const ResumoRadar(),
    this.avisos = const [],
  });

  factory RadarCompleto.fromJson(Map<String, dynamic> j) {
    final p = mapaN(j['parametros']);
    return RadarCompleto(
      escopo: txt(j['escopo']),
      anoEleicao: inteiroN(p?['ano']),
      uf: txtN(p?['uf']),
      municipioNome: txtN(p?['municipioNome']),
      linhas: listaMapas(j['linhas']).map(LinhaRadar.fromJson).toList(),
      alertas: listaMapas(
        j['alertas'],
      ).map(AlertaRadarCompleto.fromJson).toList(),
      resumo: ResumoRadar.fromJson(mapaN(j['resumo'])),
      avisos: listaTextos(j['avisos']),
    );
  }
}
