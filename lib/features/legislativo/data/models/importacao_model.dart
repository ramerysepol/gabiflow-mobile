// Importacao pelo link: extracao por IA -> previa editavel -> confirmacao.

import 'json_util.dart';

class TramitacaoImportada {
  const TramitacaoImportada({this.data, this.orgao, this.descricao = ''});

  /// AAAA-MM-DD ou nulo (sem data o item e' ignorado pelo servidor).
  final String? data;
  final String? orgao;
  final String descricao;

  TramitacaoImportada copyWith({
    String? Function()? data,
    String? Function()? orgao,
    String? descricao,
  }) => TramitacaoImportada(
    data: data != null ? data() : this.data,
    orgao: orgao != null ? orgao() : this.orgao,
    descricao: descricao ?? this.descricao,
  );

  factory TramitacaoImportada.fromJson(Map<String, dynamic> j) =>
      TramitacaoImportada(
        data: _dia(j['data']),
        orgao: texto(j['orgao']),
        descricao: textoOu(j['descricao']),
      );

  Map<String, dynamic> toJson() => {
    'data': data,
    'orgao': orgao,
    'descricao': descricao,
  };
}

String? _dia(Object? v) {
  final t = texto(v);
  return t == null ? null : (t.length >= 10 ? t.substring(0, 10) : t);
}

class DadosImportacao {
  const DadosImportacao({
    required this.tipo,
    required this.numero,
    required this.ano,
    required this.ementa,
    this.autoria,
    this.dataApresentacao,
    this.situacao,
    this.orgaoAtual,
    this.tramitacoes = const [],
  });

  final String tipo;
  final String numero;
  final int ano;
  final String ementa;
  final String? autoria;
  final String? dataApresentacao;
  final String? situacao;
  final String? orgaoAtual;
  final List<TramitacaoImportada> tramitacoes;

  factory DadosImportacao.fromJson(Map<String, dynamic> j) => DadosImportacao(
    tipo: textoOu(j['tipo']),
    numero: textoOu(j['numero']),
    ano: inteiro(j['ano'], DateTime.now().year),
    ementa: textoOu(j['ementa']),
    autoria: texto(j['autoria']),
    dataApresentacao: _dia(j['dataApresentacao']),
    situacao: texto(j['situacao']),
    orgaoAtual: texto(j['orgaoAtual']),
    tramitacoes: listaMapas(
      j['tramitacoes'],
    ).map(TramitacaoImportada.fromJson).toList(),
  );
}

class PreviaImportacao {
  const PreviaImportacao({
    required this.url,
    this.titulo,
    this.dados,
    this.jaExisteId,
    this.jaExisteIdentificacao,
    this.textoTruncado = false,
  });

  final String url;
  final String? titulo;

  /// Nulo quando a IA nao reconheceu uma proposicao na pagina.
  final DadosImportacao? dados;
  final int? jaExisteId;
  final String? jaExisteIdentificacao;
  final bool textoTruncado;

  bool get jaExiste => jaExisteId != null;

  factory PreviaImportacao.fromJson(Map<String, dynamic> j) {
    final ja = j['jaExiste'] is Map ? mapa(j['jaExiste']) : null;
    return PreviaImportacao(
      url: textoOu(j['url']),
      titulo: texto(j['titulo']),
      dados: j['dados'] is Map
          ? DadosImportacao.fromJson(mapa(j['dados']))
          : null,
      jaExisteId: ja == null ? null : inteiroOuNulo(ja['id']),
      jaExisteIdentificacao: ja == null ? null : texto(ja['identificacao']),
      textoTruncado: booleano(j['textoTruncado']),
    );
  }
}
