// Detalhe da destinação: eventos, documentos, prazos e lançamentos.

import '../../../../core/formatacao/data_hora.dart';
import 'destinacao_modelos.dart';
import 'leitura.dart';

class EventoEmenda {
  final int id;
  final String tipo;
  final String descricao;
  final Map<String, dynamic> dados;
  final PessoaRef? usuario;
  final bool visivelPublico;
  final DateTime? criadoEm;
  const EventoEmenda({
    required this.id,
    required this.tipo,
    required this.descricao,
    this.dados = const {},
    this.usuario,
    this.visivelPublico = false,
    this.criadoEm,
  });

  factory EventoEmenda.fromJson(Map<String, dynamic> j) => EventoEmenda(
    id: inteiro(j['id']),
    tipo: txt(j['tipo']),
    descricao: txt(j['descricao']),
    dados: mapaN(j['dados']) ?? const {},
    usuario: PessoaRef.de(j['user']),
    visivelPublico: booleano(j['visivelPublico']),
    criadoEm: lerData(j['createdAt']),
  );

  /// Texto adicional mostrado em citação (aviso enviado / comentário longo).
  String? get textoExtra {
    if (tipo == 'aviso_enviado' && dados['mensagem'] is String) {
      return dados['mensagem'] as String;
    }
    if (tipo == 'comentario' &&
        dados['texto'] is String &&
        dados['texto'] != descricao) {
      return dados['texto'] as String;
    }
    return null;
  }
}

class DocumentoEmenda {
  final int id;
  final String tipo;
  final String nomeOriginal;
  final String? mime;
  final int? tamanho;
  final bool publico;
  final PessoaRef? enviadoPor;
  final DateTime? criadoEm;

  /// Caminho relativo da API para baixar o arquivo.
  final String url;
  const DocumentoEmenda({
    required this.id,
    required this.tipo,
    required this.nomeOriginal,
    this.mime,
    this.tamanho,
    this.publico = false,
    this.enviadoPor,
    this.criadoEm,
    required this.url,
  });

  bool get ehImagem => (mime ?? '').startsWith('image/');

  factory DocumentoEmenda.fromJson(Map<String, dynamic> j) => DocumentoEmenda(
    id: inteiro(j['id']),
    tipo: txt(j['tipo']),
    nomeOriginal: txt(j['nomeOriginal']),
    mime: txtN(j['mime']),
    tamanho: inteiroN(j['tamanho']),
    publico: booleano(j['publico']),
    enviadoPor: PessoaRef.de(j['uploadedBy']),
    criadoEm: lerData(j['createdAt']),
    url: txt(j['url']),
  );
}

class PrazoEmenda {
  final int id;
  final int emendaId;
  final int? destinacaoId;
  final String tipo;
  final String descricao;
  final DateTime? data;
  final int diasRestantes;
  final int alertarDias;
  final bool concluido;
  const PrazoEmenda({
    required this.id,
    required this.emendaId,
    this.destinacaoId,
    required this.tipo,
    required this.descricao,
    this.data,
    required this.diasRestantes,
    required this.alertarDias,
    required this.concluido,
  });

  factory PrazoEmenda.fromJson(Map<String, dynamic> j) => PrazoEmenda(
    id: inteiro(j['id']),
    emendaId: inteiro(j['emendaId']),
    destinacaoId: inteiroN(j['destinacaoId']),
    tipo: txt(j['tipo']),
    descricao: txt(j['descricao']),
    data: lerData(j['data']),
    diasRestantes: inteiro(j['diasRestantes']),
    alertarDias: inteiro(j['alertarDias']),
    concluido: booleano(j['concluido']),
  );
}

class LancamentoVinculado {
  final int id;
  final String descricao;
  final double valor;
  final String status;
  final String competencia;
  const LancamentoVinculado({
    required this.id,
    required this.descricao,
    required this.valor,
    required this.status,
    required this.competencia,
  });

  factory LancamentoVinculado.fromJson(Map<String, dynamic> j) =>
      LancamentoVinculado(
        id: inteiro(j['id']),
        descricao: txt(j['descricao']),
        valor: numD(j['valor']),
        status: txt(j['status']),
        competencia: txt(j['competencia']),
      );
}

class DestinacaoDetalhe {
  final DestinacaoResumo base;
  final String? codigoExterno;
  final String? convenioNumero;
  final int? beneficiariosEstimados;
  final String? observacoes;
  final List<EventoEmenda> eventos;
  final List<DocumentoEmenda> documentos;
  final List<PrazoEmenda> prazos;
  final List<LancamentoVinculado> lancamentos;

  /// Página pública (Publicar).
  final String? tituloPublico;
  final String? descricaoPublica;
  final String? slugPublico;
  final String? urlPublica;

  const DestinacaoDetalhe({
    required this.base,
    this.codigoExterno,
    this.convenioNumero,
    this.beneficiariosEstimados,
    this.observacoes,
    this.eventos = const [],
    this.documentos = const [],
    this.prazos = const [],
    this.lancamentos = const [],
    this.tituloPublico,
    this.descricaoPublica,
    this.slugPublico,
    this.urlPublica,
  });

  int get id => base.id;

  factory DestinacaoDetalhe.fromJson(Map<String, dynamic> j) {
    final eventos = listaMapas(j['eventos']).map(EventoEmenda.fromJson).toList()
      ..sort(
        (a, b) =>
            (b.criadoEm ?? DateTime(0)).compareTo(a.criadoEm ?? DateTime(0)),
      );
    return DestinacaoDetalhe(
      base: DestinacaoResumo.fromJson(j),
      codigoExterno: txtN(j['codigoExterno']),
      convenioNumero: txtN(j['convenioNumero']),
      beneficiariosEstimados: inteiroN(j['beneficiariosEstimados']),
      observacoes: txtN(j['observacoes']),
      eventos: eventos,
      documentos: listaMapas(
        j['documentos'],
      ).map(DocumentoEmenda.fromJson).toList(),
      prazos: listaMapas(j['prazos']).map(PrazoEmenda.fromJson).toList(),
      lancamentos: listaMapas(
        j['lancamentos'],
      ).map(LancamentoVinculado.fromJson).toList(),
      tituloPublico: txtN(j['tituloPublico']),
      descricaoPublica: txtN(j['descricaoPublica']),
      slugPublico: txtN(j['slugPublico']),
      urlPublica: txtN(j['urlPublica']),
    );
  }
}
