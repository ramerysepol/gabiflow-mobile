// Alertas e painel do Legislativo.

import 'json_util.dart';
import 'proposicao_model.dart';
import 'sessao_model.dart';

class Alerta {
  const Alerta({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.lido,
    this.proposicaoId,
    this.sessaoId,
    this.mensagem,
    this.urlInterna,
    this.lidoEm,
    this.criadoEm,
    this.identificacao,
  });

  final int id;
  final String tipo;
  final int? proposicaoId;
  final int? sessaoId;
  final String titulo;
  final String? mensagem;
  final String? urlInterna;
  final bool lido;
  final DateTime? lidoEm;
  final DateTime? criadoEm;
  final String? identificacao;

  Alerta comLido(bool v) => Alerta(
    id: id,
    tipo: tipo,
    titulo: titulo,
    lido: v,
    proposicaoId: proposicaoId,
    sessaoId: sessaoId,
    mensagem: mensagem,
    urlInterna: urlInterna,
    lidoEm: v ? (lidoEm ?? DateTime.now()) : null,
    criadoEm: criadoEm,
    identificacao: identificacao,
  );

  factory Alerta.fromJson(Map<String, dynamic> j) => Alerta(
    id: inteiro(j['id']),
    tipo: textoOu(j['tipo'], 'tramitacao'),
    proposicaoId: inteiroOuNulo(j['proposicaoId']),
    sessaoId: inteiroOuNulo(j['sessaoId']),
    titulo: textoOu(j['titulo']),
    mensagem: texto(j['mensagem']),
    urlInterna: texto(j['urlInterna']),
    lido: booleano(j['lido']),
    lidoEm: dataJson(j['lidoEm']),
    criadoEm: dataJson(j['createdAt']),
    identificacao: j['proposicao'] is Map
        ? texto(mapa(j['proposicao'])['identificacao'])
        : null,
  );
}

class PaginaAlertas {
  const PaginaAlertas({
    required this.items,
    required this.total,
    required this.naoLidos,
    required this.pagina,
    required this.limite,
  });

  final List<Alerta> items;
  final int total;
  final int naoLidos;
  final int pagina;
  final int limite;

  factory PaginaAlertas.fromJson(Map<String, dynamic> j) => PaginaAlertas(
    items: listaMapas(j['items']).map(Alerta.fromJson).toList(),
    total: inteiro(j['total']),
    naoLidos: inteiro(j['naoLidos']),
    pagina: inteiro(j['pagina'], 1),
    limite: inteiro(j['limite'], 30),
  );
}

class EmendaTerceiro {
  const EmendaTerceiro({
    required this.id,
    required this.valorEmpenhado,
    this.autor,
    this.funcao,
    this.subfuncao,
    this.localidade,
    this.criadoEm,
    this.codigoEmenda,
    this.ano,
    this.tipo,
    this.numero,
    this.valorPago = 0,
    this.eDoParlamentar = false,
    this.monitoradoId,
  });

  final int id;
  final String? autor;
  final String? funcao;
  final String? subfuncao;
  final String? localidade;
  final double valorEmpenhado;
  final double valorPago;
  final DateTime? criadoEm;
  final String? codigoEmenda;
  final int? ano;
  final String? tipo;
  final String? numero;
  final bool eDoParlamentar;
  final int? monitoradoId;

  /// "EMD 12/2025" (partes que existirem).
  String get identificacao {
    final base = [tipo, numero].whereType<String>().join(' ');
    return ano == null ? base : (base.isEmpty ? '$ano' : '$base/$ano');
  }

  factory EmendaTerceiro.fromJson(Map<String, dynamic> j) => EmendaTerceiro(
    id: inteiro(j['id']),
    autor: texto(j['nomeAutor']) ?? texto(j['autor']),
    funcao: texto(j['funcao']),
    subfuncao: texto(j['subfuncao']),
    localidade: texto(j['localidade']),
    valorEmpenhado: decimal(j['valorEmpenhado']),
    valorPago: decimal(j['valorPago']),
    criadoEm: dataJson(j['createdAt']),
    codigoEmenda: texto(j['codigoEmenda']),
    ano: inteiroOuNulo(j['ano']),
    tipo: texto(j['tipo']),
    numero: texto(j['numero']),
    eDoParlamentar: booleano(j['eDoParlamentar']),
    monitoradoId: inteiroOuNulo(j['monitoradoId']),
  );
}

class KpisLegislativo {
  const KpisLegislativo({
    this.emTramitacao = 0,
    this.aprovadasNoAno = 0,
    this.tramitadasSemana = 0,
    this.alertasNaoLidos = 0,
  });

  final int emTramitacao;
  final int aprovadasNoAno;
  final int tramitadasSemana;
  final int alertasNaoLidos;

  factory KpisLegislativo.fromJson(Map<String, dynamic> j) => KpisLegislativo(
    emTramitacao: inteiro(j['emTramitacao']),
    aprovadasNoAno: inteiro(j['aprovadasNoAno']),
    tramitadasSemana: inteiro(j['tramitadasSemana']),
    alertasNaoLidos: inteiro(j['alertasNaoLidos']),
  );
}

class StatusSync {
  const StatusSync({
    this.ultimaEm,
    this.erro,
    this.fonte,
    this.configurada = false,
  });
  final DateTime? ultimaEm;
  final String? erro;
  final String? fonte;
  final bool configurada;

  factory StatusSync.fromJson(Map<String, dynamic> j) => StatusSync(
    ultimaEm: dataJson(j['ultimaEm']),
    erro: texto(j['erro']),
    fonte: texto(j['fonte']),
    configurada: booleano(j['configurada']),
  );
}

class PainelLegislativo {
  const PainelLegislativo({
    required this.kpis,
    required this.sync,
    this.ultimasTramitacoes = const [],
    this.proximasSessoes = const [],
    this.emendasTerceiros = const [],
  });

  final KpisLegislativo kpis;
  final List<Tramitacao> ultimasTramitacoes;
  final List<SessaoResumo> proximasSessoes;
  final List<EmendaTerceiro> emendasTerceiros;
  final StatusSync sync;

  factory PainelLegislativo.fromJson(Map<String, dynamic> j) =>
      PainelLegislativo(
        kpis: KpisLegislativo.fromJson(mapa(j['kpis'])),
        ultimasTramitacoes: listaMapas(
          j['ultimasTramitacoes'],
        ).map(Tramitacao.fromJson).toList(),
        proximasSessoes: listaMapas(
          j['proximasSessoes'],
        ).map(SessaoResumo.fromJson).toList(),
        emendasTerceiros: listaMapas(
          j['emendasTerceirosRecentes'],
        ).map(EmendaTerceiro.fromJson).toList(),
        sync: StatusSync.fromJson(mapa(j['sync'])),
      );
}

/// Resultado de POST /sincronizar (so o que a tela mostra).
class ResultadoSync {
  const ResultadoSync({
    this.executado = true,
    this.motivo,
    this.erro,
    this.novas = 0,
    this.atualizadas = 0,
    this.tramitacoesNovas = 0,
    this.votacoesNovas = 0,
    this.alertas = 0,
  });

  final bool executado;
  final String? motivo;
  final String? erro;
  final int novas;
  final int atualizadas;
  final int tramitacoesNovas;
  final int votacoesNovas;
  final int alertas;

  factory ResultadoSync.fromJson(Map<String, dynamic> j) => ResultadoSync(
    executado: j['executado'] != false,
    motivo: texto(j['motivo']),
    erro: texto(j['erro']),
    novas: inteiro(j['proposicoesNovas']),
    atualizadas: inteiro(j['proposicoesAtualizadas']),
    tramitacoesNovas: inteiro(j['tramitacoesNovas']),
    votacoesNovas: inteiro(j['votacoesNovas']),
    alertas: inteiro(j['alertas']),
  );
}
