// Proposicoes, tramitacoes e votacoes (espelha lib/legislativo-ui/tipos.ts).

import 'json_util.dart';

class Proposicao {
  const Proposicao({
    required this.id,
    required this.identificacao,
    required this.ementa,
    required this.relacao,
    required this.origem,
    required this.situacaoGrupo,
    this.idExterno,
    this.autoria,
    this.dataApresentacao,
    this.situacao,
    this.situacaoEm,
    this.orgaoAtual,
    this.regime,
    this.urlExterna,
    this.urlInteiroTeor,
    this.tema,
    this.palavrasChave = const [],
    this.projetoLeiId,
    this.ultimaTramitacaoEm,
    this.syncEm,
    this.arquivadaLocalmente = false,
    this.pendenteVinculo = false,
    this.naPauta = false,
    this.qtdTramitacoes = 0,
  });

  final int id;
  final String? idExterno;
  final String identificacao;
  final String ementa;
  final String? autoria;
  final String relacao;
  final String origem;
  final DateTime? dataApresentacao;
  final String? situacao;
  final String situacaoGrupo;
  final DateTime? situacaoEm;
  final String? orgaoAtual;
  final String? regime;
  final String? urlExterna;
  final String? urlInteiroTeor;
  final String? tema;
  final List<String> palavrasChave;
  final int? projetoLeiId;
  final DateTime? ultimaTramitacaoEm;
  final DateTime? syncEm;
  final bool arquivadaLocalmente;
  final bool pendenteVinculo;
  final bool naPauta;
  final int qtdTramitacoes;

  /// So proposicoes com id na fonte podem ser sincronizadas uma a uma.
  bool get sincronizavel => idExterno != null;

  factory Proposicao.fromJson(Map<String, dynamic> j) => Proposicao(
    id: inteiro(j['id']),
    idExterno: texto(j['idExterno']),
    identificacao: textoOu(j['identificacao']),
    ementa: textoOu(j['ementa']),
    autoria: texto(j['autoria']),
    relacao: textoOu(j['relacao'], 'autor'),
    origem: textoOu(j['origem'], 'manual'),
    dataApresentacao: dataJson(j['dataApresentacao']),
    situacao: texto(j['situacao']),
    situacaoGrupo: textoOu(j['situacaoGrupo'], 'desconhecida'),
    situacaoEm: dataJson(j['situacaoEm']),
    orgaoAtual: texto(j['orgaoAtual']),
    regime: texto(j['regime']),
    urlExterna: texto(j['urlExterna']),
    urlInteiroTeor: texto(j['urlInteiroTeor']),
    tema: texto(j['tema']),
    palavrasChave: listaTexto(j['palavrasChave']),
    projetoLeiId: inteiroOuNulo(j['projetoLeiId']),
    ultimaTramitacaoEm: dataJson(j['ultimaTramitacaoEm']),
    syncEm: dataJson(j['syncEm']),
    arquivadaLocalmente: booleano(j['arquivadaLocalmente']),
    pendenteVinculo: booleano(j['pendenteVinculo']),
    naPauta: booleano(j['naPauta']),
    qtdTramitacoes: inteiro(j['qtdTramitacoes']),
  );
}

class Tramitacao {
  const Tramitacao({
    required this.id,
    required this.proposicaoId,
    required this.descricao,
    this.data,
    this.orgao,
    this.situacao,
    this.despacho,
    this.url,
    this.identificacao,
  });

  final int id;
  final int proposicaoId;
  final DateTime? data;
  final String? orgao;
  final String descricao;
  final String? situacao;
  final String? despacho;
  final String? url;

  /// So no painel ("PL 123/2025").
  final String? identificacao;

  factory Tramitacao.fromJson(Map<String, dynamic> j) => Tramitacao(
    id: inteiro(j['id']),
    proposicaoId: inteiro(j['proposicaoId']),
    data: dataJson(j['data']),
    orgao: texto(j['orgao']),
    descricao: textoOu(j['descricao']),
    situacao: texto(j['situacao']),
    despacho: texto(j['despacho']),
    url: texto(j['url']),
    identificacao: texto(j['identificacao']),
  );
}

class Votacao {
  const Votacao({
    required this.id,
    required this.descricao,
    required this.resultado,
    required this.votoParlamentar,
    this.data,
    this.orgao,
    this.votosSim,
    this.votosNao,
    this.votosAbstencao,
  });

  final int id;
  final DateTime? data;
  final String? orgao;
  final String descricao;
  final String resultado;
  final int? votosSim;
  final int? votosNao;
  final int? votosAbstencao;
  final String votoParlamentar;

  /// "12 sim · 3 não · 1 abst." (ou "—").
  String get placar {
    final p = <String>[
      if (votosSim != null) '$votosSim sim',
      if (votosNao != null) '$votosNao não',
      if ((votosAbstencao ?? 0) > 0) '$votosAbstencao abst.',
    ];
    return p.isEmpty ? '—' : p.join(' · ');
  }

  factory Votacao.fromJson(Map<String, dynamic> j) => Votacao(
    id: inteiro(j['id']),
    data: dataJson(j['data']),
    orgao: texto(j['orgao']),
    descricao: textoOu(j['descricao']),
    resultado: textoOu(j['resultado'], 'desconhecido'),
    votosSim: inteiroOuNulo(j['votosSim']),
    votosNao: inteiroOuNulo(j['votosNao']),
    votosAbstencao: inteiroOuNulo(j['votosAbstencao']),
    votoParlamentar: textoOu(j['votoParlamentar'], 'nao_informado'),
  );
}
