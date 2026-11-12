// Modelos do envelope (emenda): lista com totais e detalhe.

import '../../../../core/formatacao/data_hora.dart';
import 'destinacao_detalhe_modelos.dart';
import 'destinacao_modelos.dart';
import 'leitura.dart';

class TotaisEmenda {
  final double destinado;
  final double empenhado;
  final double liquidado;
  final double pago;
  final double executado;
  final double saldo;
  const TotaisEmenda({
    this.destinado = 0,
    this.empenhado = 0,
    this.liquidado = 0,
    this.pago = 0,
    this.executado = 0,
    this.saldo = 0,
  });

  factory TotaisEmenda.fromJson(Map<String, dynamic>? j) => TotaisEmenda(
    destinado: numD(j?['destinado']),
    empenhado: numD(j?['empenhado']),
    liquidado: numD(j?['liquidado']),
    pago: numD(j?['pago']),
    executado: numD(j?['executado']),
    saldo: numD(j?['saldo']),
  );
}

class EmendaResumo {
  final int id;
  final int ano;
  final String esfera;
  final String tipo;
  final String? numeroOficial;
  final String titulo;
  final double valorTotal;
  final String status;
  final TotaisEmenda totais;
  final int qtdDestinacoes;
  final DateTime? atualizadaEm;

  const EmendaResumo({
    required this.id,
    required this.ano,
    required this.esfera,
    required this.tipo,
    this.numeroOficial,
    required this.titulo,
    required this.valorTotal,
    required this.status,
    required this.totais,
    required this.qtdDestinacoes,
    this.atualizadaEm,
  });

  factory EmendaResumo.fromJson(Map<String, dynamic> j) => EmendaResumo(
    id: inteiro(j['id']),
    ano: inteiro(j['ano']),
    esfera: txt(j['esfera']),
    tipo: txt(j['tipo']),
    numeroOficial: txtN(j['numeroOficial']),
    titulo: txt(j['titulo']),
    valorTotal: numD(j['valorTotal']),
    status: txt(j['status']),
    totais: TotaisEmenda.fromJson(mapaN(j['totais'])),
    qtdDestinacoes: inteiro(j['qtdDestinacoes']),
    atualizadaEm: lerData(j['updatedAt']),
  );
}

/// Totais do filtro inteiro (não só da página).
class TotaisFiltroEmendas {
  final double valorTotal;
  final TotaisEmenda totais;
  const TotaisFiltroEmendas(this.valorTotal, this.totais);

  factory TotaisFiltroEmendas.fromJson(Map<String, dynamic>? j) =>
      TotaisFiltroEmendas(numD(j?['valorTotal']), TotaisEmenda.fromJson(j));
}

class ListaEmendasResultado {
  final List<EmendaResumo> items;
  final int total;
  final int pagina;
  final int limite;
  final TotaisFiltroEmendas totais;
  const ListaEmendasResultado({
    this.items = const [],
    this.total = 0,
    this.pagina = 1,
    this.limite = 24,
    this.totais = const TotaisFiltroEmendas(0, TotaisEmenda()),
  });

  factory ListaEmendasResultado.fromJson(Map<String, dynamic> j) =>
      ListaEmendasResultado(
        items: listaMapas(j['items']).map(EmendaResumo.fromJson).toList(),
        total: inteiro(j['total']),
        pagina: inteiro(j['page']),
        limite: inteiro(j['limit']),
        totais: TotaisFiltroEmendas.fromJson(mapaN(j['totais'])),
      );
}

class EmendaDetalhe {
  final EmendaResumo base;
  final String? autorNome;
  final String? funcaoOrcamentaria;
  final String? observacoes;
  final List<DestinacaoResumo> destinacoes;
  final List<PrazoEmenda> prazos;
  final List<EventoEmenda> eventos;

  const EmendaDetalhe({
    required this.base,
    this.autorNome,
    this.funcaoOrcamentaria,
    this.observacoes,
    this.destinacoes = const [],
    this.prazos = const [],
    this.eventos = const [],
  });

  int get id => base.id;

  factory EmendaDetalhe.fromJson(Map<String, dynamic> j) {
    final eventos = listaMapas(j['eventos']).map(EventoEmenda.fromJson).toList()
      ..sort(
        (a, b) =>
            (b.criadoEm ?? DateTime(0)).compareTo(a.criadoEm ?? DateTime(0)),
      );
    return EmendaDetalhe(
      base: EmendaResumo.fromJson(j),
      autorNome: txtN(j['autorNome']),
      funcaoOrcamentaria: txtN(j['funcaoOrcamentaria']),
      observacoes: txtN(j['observacoes']),
      destinacoes: listaMapas(
        j['destinacoes'],
      ).map(DestinacaoResumo.fromJson).toList(),
      prazos: listaMapas(j['prazos']).map(PrazoEmenda.fromJson).toList(),
      eventos: eventos,
    );
  }
}
