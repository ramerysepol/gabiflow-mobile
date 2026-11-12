// Monitorados (parlamentares e temas) e emendas de terceiros para a base.

import 'alerta_painel_model.dart';
import 'json_util.dart';
import 'proposicao_model.dart';

class Monitorado {
  const Monitorado({
    required this.id,
    required this.tipo,
    required this.nome,
    this.idExterno,
    this.partido,
    this.termos = const [],
    this.motivo,
    this.ativo = true,
    this.syncEm,
    this.qtdProposicoes = 0,
  });

  final int id;

  /// 'parlamentar' ou 'tema'.
  final String tipo;
  final String nome;
  final String? idExterno;
  final String? partido;
  final List<String> termos;
  final String? motivo;
  final bool ativo;
  final DateTime? syncEm;
  final int qtdProposicoes;

  bool get ehTema => tipo == 'tema';

  /// Parlamentar sem identificador na fonte nao tem proposicoes sincronizadas.
  bool get semIdNaFonte => !ehTema && idExterno == null;

  factory Monitorado.fromJson(Map<String, dynamic> j) => Monitorado(
    id: inteiro(j['id']),
    tipo: textoOu(j['tipo'], 'parlamentar'),
    nome: textoOu(j['nome']),
    idExterno: texto(j['idExterno']),
    partido: texto(j['partido']),
    termos: listaTexto(j['termos']),
    motivo: texto(j['motivo']),
    ativo: j['ativo'] == null ? true : booleano(j['ativo']),
    syncEm: dataJson(j['syncEm']),
    qtdProposicoes: inteiro(j['qtdProposicoes']),
  );
}

/// GET /monitorados/:id/proposicoes.
class ProposicoesDoMonitorado {
  const ProposicoesDoMonitorado({
    required this.monitorado,
    required this.items,
    required this.total,
    required this.pagina,
  });

  final Monitorado monitorado;
  final List<Proposicao> items;
  final int total;
  final int pagina;

  factory ProposicoesDoMonitorado.fromJson(Map<String, dynamic> j) =>
      ProposicoesDoMonitorado(
        monitorado: Monitorado.fromJson(mapa(j['monitorado'])),
        items: listaMapas(j['items']).map(Proposicao.fromJson).toList(),
        total: inteiro(j['total']),
        pagina: inteiro(j['pagina'], 1),
      );
}

/// Candidato de uma busca de parlamentar na fonte da Casa.
class ParlamentarExterno {
  const ParlamentarExterno({
    required this.idExterno,
    required this.nome,
    this.partido,
    this.uf,
    this.extra = const {},
  });

  final String idExterno;
  final String nome;
  final String? partido;
  final String? uf;
  final Map<String, dynamic> extra;

  /// "PT · BA · legislatura 57 · id 123".
  String get legenda {
    final leg = extra['idLegislatura'];
    return [
      partido,
      uf,
      if (leg != null) 'legislatura $leg',
      'id $idExterno',
    ].whereType<String>().join(' · ');
  }

  factory ParlamentarExterno.fromJson(Map<String, dynamic> j) =>
      ParlamentarExterno(
        idExterno: textoOu(j['idExterno']),
        nome: textoOu(j['nome']),
        partido: texto(j['partido']),
        uf: texto(j['uf']),
        extra: mapa(j['extra']),
      );
}

class TotalPorAutor {
  const TotalPorAutor({
    required this.nomeAutor,
    required this.quantidade,
    required this.valorEmpenhado,
    required this.valorPago,
    required this.eDoParlamentar,
  });

  final String nomeAutor;
  final int quantidade;
  final double valorEmpenhado;
  final double valorPago;
  final bool eDoParlamentar;

  factory TotalPorAutor.fromJson(Map<String, dynamic> j) => TotalPorAutor(
    nomeAutor: textoOu(j['nomeAutor']),
    quantidade: inteiro(j['quantidade']),
    valorEmpenhado: decimal(j['valorEmpenhado']),
    valorPago: decimal(j['valorPago']),
    eDoParlamentar: booleano(j['eDoParlamentar']),
  );
}

/// GET /emendas-terceiros.
class PaginaEmendasTerceiros {
  const PaginaEmendasTerceiros({
    this.items = const [],
    this.total = 0,
    this.pagina = 1,
    this.totaisPorAutor = const [],
    this.anos = const [],
    this.ultimaSyncEm,
  });

  final List<EmendaTerceiro> items;
  final int total;
  final int pagina;
  final List<TotalPorAutor> totaisPorAutor;
  final List<int> anos;
  final DateTime? ultimaSyncEm;

  factory PaginaEmendasTerceiros.fromJson(Map<String, dynamic> j) =>
      PaginaEmendasTerceiros(
        items: listaMapas(j['items']).map(EmendaTerceiro.fromJson).toList(),
        total: inteiro(j['total']),
        pagina: inteiro(j['pagina'], 1),
        totaisPorAutor: listaMapas(
          j['totaisPorAutor'],
        ).map(TotalPorAutor.fromJson).toList(),
        anos:
            (j['anos'] is List ? j['anos'] as List<Object?> : const <Object?>[])
                .map((e) => inteiro(e))
                .where((a) => a > 0)
                .toList(),
        ultimaSyncEm: dataJson(j['ultimaSyncEm']),
      );
}
