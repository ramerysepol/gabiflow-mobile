// Detalhe da proposicao (cabecalho + abas) e resultados das acoes.

import 'json_util.dart';
import 'proposicao_model.dart';

class ProjetoVinculado {
  const ProjetoVinculado({
    required this.id,
    required this.titulo,
    required this.status,
    this.numero,
  });

  final int id;
  final String titulo;
  final String status;
  final String? numero;

  factory ProjetoVinculado.fromJson(Map<String, dynamic> j) => ProjetoVinculado(
    id: inteiro(j['id']),
    titulo: textoOu(j['titulo']),
    status: textoOu(j['status']),
    numero: texto(j['numero']),
  );
}

/// Sessao em que a proposicao apareceu na pauta (aba "Pauta").
class PautaDaProposicao {
  const PautaDaProposicao({
    required this.sessaoId,
    required this.data,
    required this.tipo,
    required this.ordem,
    this.hora,
    this.titulo,
    this.orgao,
    this.regime,
    this.resultado,
  });

  final int sessaoId;
  final String data; // AAAA-MM-DD
  final String? hora;
  final String tipo;
  final String? titulo;
  final String? orgao;
  final int ordem;
  final String? regime;
  final String? resultado;

  factory PautaDaProposicao.fromJson(Map<String, dynamic> j) =>
      PautaDaProposicao(
        sessaoId: inteiro(j['sessaoId']),
        data: textoOu(j['data']).split('T').first,
        hora: texto(j['hora']),
        tipo: textoOu(j['tipo'], 'outra'),
        titulo: texto(j['titulo']),
        orgao: texto(j['orgao']),
        ordem: inteiro(j['ordem']),
        regime: texto(j['regime']),
        resultado: texto(j['resultado']),
      );
}

class ProposicaoDetalhe {
  const ProposicaoDetalhe({
    required this.proposicao,
    this.notas,
    this.tramitacoes = const [],
    this.votacoes = const [],
    this.pautas = const [],
    this.projeto,
  });

  final Proposicao proposicao;
  final String? notas;
  final List<Tramitacao> tramitacoes;
  final List<Votacao> votacoes;
  final List<PautaDaProposicao> pautas;
  final ProjetoVinculado? projeto;

  int? get projetoId => projeto?.id ?? proposicao.projetoLeiId;

  /// True quando o JSON tem o formato de detalhe (lista de tramitacoes).
  static bool ehDetalhe(Object? v) => v is Map && v['tramitacoes'] is List;

  factory ProposicaoDetalhe.fromJson(
    Map<String, dynamic> j,
  ) => ProposicaoDetalhe(
    proposicao: Proposicao.fromJson(j),
    notas: texto(j['notas']),
    tramitacoes: listaMapas(j['tramitacoes']).map(Tramitacao.fromJson).toList(),
    votacoes: listaMapas(j['votacoes']).map(Votacao.fromJson).toList(),
    pautas: listaMapas(j['pautas']).map(PautaDaProposicao.fromJson).toList(),
    projeto: j['projeto'] is Map
        ? ProjetoVinculado.fromJson(mapa(j['projeto']))
        : null,
  );
}

/// Pagina da lista de proposicoes.
class PaginaProposicoes {
  const PaginaProposicoes({
    required this.items,
    required this.total,
    required this.pagina,
    required this.limite,
  });

  final List<Proposicao> items;
  final int total;
  final int pagina;
  final int limite;

  factory PaginaProposicoes.fromJson(Map<String, dynamic> j) =>
      PaginaProposicoes(
        items: listaMapas(j['items']).map(Proposicao.fromJson).toList(),
        total: inteiro(j['total']),
        pagina: inteiro(j['pagina'], 1),
        limite: inteiro(j['limite'], 20),
      );
}

/// Monitorado (so id e nome: alimenta o filtro da lista; o cadastro e' da fase B).
class MonitoradoResumo {
  const MonitoradoResumo({required this.id, required this.nome});
  final int id;
  final String nome;

  factory MonitoradoResumo.fromJson(Map<String, dynamic> j) =>
      MonitoradoResumo(id: inteiro(j['id']), nome: textoOu(j['nome']));
}
