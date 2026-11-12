// Sessoes, pauta e briefing (espelha SessaoResumo/SessaoDetalhe/Briefing).

import 'json_util.dart';

class ContagensSessao {
  const ContagensSessao({
    this.itens = 0,
    this.doParlamentar = 0,
    this.deMonitorado = 0,
  });
  final int itens;
  final int doParlamentar;
  final int deMonitorado;

  factory ContagensSessao.fromJson(Map<String, dynamic> j) => ContagensSessao(
    itens: inteiro(j['itens']),
    doParlamentar: inteiro(j['doParlamentar']),
    deMonitorado: inteiro(j['deMonitorado']),
  );
}

class SessaoResumo {
  const SessaoResumo({
    required this.id,
    required this.tipo,
    required this.data,
    this.hora,
    this.titulo,
    this.orgao,
    this.situacao,
    this.url,
    this.pautaSyncEm,
    this.contagens = const ContagensSessao(),
    this.briefingStatus,
    this.briefingEnviadoEm,
  });

  final int id;
  final String tipo;
  final String data; // AAAA-MM-DD
  final String? hora;
  final String? titulo;
  final String? orgao;
  final String? situacao;
  final String? url;
  final DateTime? pautaSyncEm;
  final ContagensSessao contagens;
  final String? briefingStatus;
  final DateTime? briefingEnviadoEm;

  factory SessaoResumo.fromJson(Map<String, dynamic> j) => SessaoResumo(
    id: inteiro(j['id']),
    tipo: textoOu(j['tipo'], 'outra'),
    data: textoOu(j['data']).split('T').first,
    hora: texto(j['hora']),
    titulo: texto(j['titulo']),
    orgao: texto(j['orgao']),
    situacao: texto(j['situacao']),
    url: texto(j['url']),
    pautaSyncEm: dataJson(j['pautaSyncEm']),
    contagens: ContagensSessao.fromJson(mapa(j['contagens'])),
    briefingStatus: texto(j['briefingStatus']),
    briefingEnviadoEm: dataJson(j['briefingEnviadoEm']),
  );
}

class ItemPauta {
  const ItemPauta({
    required this.id,
    required this.ordem,
    required this.identificacao,
    this.proposicaoId,
    this.ementa,
    this.regime,
    this.relator,
    this.resultado,
    this.doParlamentar = false,
    this.deMonitorado = false,
    this.relacao,
    this.situacaoGrupo,
    this.urlExterna,
  });

  final int id;
  final int ordem;
  final int? proposicaoId;
  final String identificacao;
  final String? ementa;
  final String? regime;
  final String? relator;
  final String? resultado;
  final bool doParlamentar;
  final bool deMonitorado;

  /// Da proposicao vinculada (quando houver).
  final String? relacao;
  final String? situacaoGrupo;
  final String? urlExterna;

  factory ItemPauta.fromJson(Map<String, dynamic> j) {
    final p = j['proposicao'] is Map ? mapa(j['proposicao']) : null;
    return ItemPauta(
      id: inteiro(j['id']),
      ordem: inteiro(j['ordem']),
      proposicaoId: inteiroOuNulo(j['proposicaoId']),
      identificacao: textoOu(j['identificacao']),
      ementa: texto(j['ementa']),
      regime: texto(j['regime']),
      relator: texto(j['relator']),
      resultado: texto(j['resultado']),
      doParlamentar: booleano(j['doParlamentar']),
      deMonitorado: booleano(j['deMonitorado']),
      relacao: p == null ? null : texto(p['relacao']),
      situacaoGrupo: p == null ? null : texto(p['situacaoGrupo']),
      urlExterna: p == null ? null : texto(p['urlExterna']),
    );
  }
}

class ItemBriefing {
  const ItemBriefing({
    required this.pautaItemId,
    required this.identificacao,
    required this.resumo,
    required this.posicao,
    required this.justificativa,
    this.relacaoBandeiras = '',
    this.impactoBase = '',
    this.riscos = const [],
    this.editado = false,
  });

  final int pautaItemId;
  final String identificacao;
  final String resumo;
  final String relacaoBandeiras;
  final String impactoBase;
  final String posicao;
  final String justificativa;
  final List<String> riscos;
  final bool editado;

  factory ItemBriefing.fromJson(Map<String, dynamic> j) => ItemBriefing(
    pautaItemId: inteiro(j['pautaItemId']),
    identificacao: textoOu(j['identificacao']),
    resumo: textoOu(j['resumo']),
    relacaoBandeiras: textoOu(j['relacaoBandeiras']),
    impactoBase: textoOu(j['impactoBase']),
    posicao: textoOu(j['posicao'], 'neutro'),
    justificativa: textoOu(j['justificativa']),
    riscos: listaTexto(j['riscos']),
    editado: texto(j['editadoEm']) != null,
  );
}

class Briefing {
  const Briefing({
    required this.status,
    this.itens = const [],
    this.resumoGeral,
    this.modelo,
    this.enviadoWhatsappEm,
    this.erro,
    this.criadoEm,
  });

  final String status; // gerando | pronto | erro
  final List<ItemBriefing> itens;
  final String? resumoGeral;
  final String? modelo;
  final DateTime? enviadoWhatsappEm;
  final String? erro;
  final DateTime? criadoEm;

  bool get pronto => status == 'pronto';
  bool get gerando => status == 'gerando';

  /// O servidor aceita gerar de novo quando passa de 10 min em "gerando":
  /// a geração anterior morreu e o briefing está preso.
  static const minutosParaPreso = 10;

  bool presoEm([DateTime? agora]) =>
      gerando &&
      criadoEm != null &&
      (agora ?? DateTime.now()).difference(criadoEm!).inMinutes >=
          minutosParaPreso;

  /// Gerando de verdade (não preso): bloqueia o botão e mantém o polling.
  bool emAndamentoEm([DateTime? agora]) => gerando && !presoEm(agora);

  factory Briefing.fromJson(Map<String, dynamic> j) => Briefing(
    status: textoOu(j['status'], 'gerando'),
    itens: listaMapas(j['itens']).map(ItemBriefing.fromJson).toList(),
    resumoGeral: texto(j['resumoGeral']),
    modelo: texto(j['modelo']),
    enviadoWhatsappEm: dataJson(j['enviadoWhatsappEm']),
    erro: texto(j['erro']),
    criadoEm: dataJson(j['createdAt']),
  );
}

class SessaoDetalhe {
  const SessaoDetalhe({
    required this.sessao,
    this.itens = const [],
    this.briefing,
  });

  final SessaoResumo sessao;
  final List<ItemPauta> itens;
  final Briefing? briefing;

  SessaoDetalhe comBriefing(Briefing b) =>
      SessaoDetalhe(sessao: sessao, itens: itens, briefing: b);

  factory SessaoDetalhe.fromJson(Map<String, dynamic> j) => SessaoDetalhe(
    sessao: SessaoResumo.fromJson(j),
    itens: listaMapas(j['itens']).map(ItemPauta.fromJson).toList(),
    briefing: j['briefing'] is Map
        ? Briefing.fromJson(mapa(j['briefing']))
        : null,
  );
}

class ResultadoEnvioBriefing {
  const ResultadoEnvioBriefing({this.telefone, this.enviadoEm});
  final String? telefone;
  final DateTime? enviadoEm;

  factory ResultadoEnvioBriefing.fromJson(Map<String, dynamic> j) =>
      ResultadoEnvioBriefing(
        telefone: texto(j['telefone']),
        enviadoEm: dataJson(j['enviadoEm']),
      );
}
