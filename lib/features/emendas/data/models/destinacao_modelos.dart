// Modelos da destinação (shapes DestinacaoResumo / DestinacaoDetalhe de
// lib/emendas/tipos.ts).

import '../../../../core/formatacao/data_hora.dart';
import 'leitura.dart';

class PessoaRef {
  final int id;
  final String nome;
  const PessoaRef(this.id, this.nome);

  static PessoaRef? de(dynamic v) {
    final m = mapaN(v);
    if (m == null) return null;
    return PessoaRef(inteiro(m['id']), txt(m['nome']));
  }
}

class Solicitante {
  /// 'eleitor' | 'lideranca'.
  final String tipo;
  final int id;
  final String nome;
  final String? telefone;
  const Solicitante(this.tipo, this.id, this.nome, this.telefone);

  static Solicitante? de(dynamic v) {
    final m = mapaN(v);
    if (m == null) return null;
    return Solicitante(
      txt(m['tipo']),
      inteiro(m['id']),
      txt(m['nome']),
      txtN(m['telefone']),
    );
  }
}

class DemandaRef {
  final int id;
  final String protocolo;
  final String titulo;
  const DemandaRef(this.id, this.protocolo, this.titulo);

  static DemandaRef? de(dynamic v) {
    final m = mapaN(v);
    if (m == null) return null;
    return DemandaRef(inteiro(m['id']), txt(m['protocolo']), txt(m['titulo']));
  }
}

class DestinacaoResumo {
  final int id;
  final int emendaId;
  final int emendaAno;
  final String emendaEsfera;
  final String emendaTipo;
  final String emendaTitulo;
  final String beneficiarioTipo;
  final String beneficiarioNome;
  final String? beneficiarioCnpj;
  final String? municipioIbge;
  final String? municipioNome;
  final String? uf;
  final String? bairro;
  final String area;
  final String objeto;
  final double valor;
  final double valorEmpenhado;
  final double valorLiquidado;
  final double valorPago;
  final String status;
  final Map<String, String?> datas;
  final String origem;
  final DemandaRef? demanda;
  final Solicitante? solicitante;
  final PessoaRef? responsavel;
  final bool publica;
  final DateTime? atualizadaEm;

  const DestinacaoResumo({
    required this.id,
    required this.emendaId,
    required this.emendaAno,
    required this.emendaEsfera,
    required this.emendaTipo,
    required this.emendaTitulo,
    required this.beneficiarioTipo,
    required this.beneficiarioNome,
    this.beneficiarioCnpj,
    this.municipioIbge,
    this.municipioNome,
    this.uf,
    this.bairro,
    required this.area,
    required this.objeto,
    required this.valor,
    required this.valorEmpenhado,
    required this.valorLiquidado,
    required this.valorPago,
    required this.status,
    this.datas = const {},
    required this.origem,
    this.demanda,
    this.solicitante,
    this.responsavel,
    this.publica = false,
    this.atualizadaEm,
  });

  /// "Cidade/UF" ou null.
  String? get municipioUf => municipioNome == null
      ? null
      : '$municipioNome${uf != null ? '/$uf' : ''}';

  factory DestinacaoResumo.fromJson(Map<String, dynamic> j) {
    final e = mapaN(j['emenda']) ?? const {};
    final b = mapaN(j['beneficiario']) ?? const {};
    final m = mapaN(j['municipio']);
    final d = mapaN(j['datas']) ?? const {};
    return DestinacaoResumo(
      id: inteiro(j['id']),
      emendaId: inteiro(j['emendaId']),
      emendaAno: inteiro(e['ano']),
      emendaEsfera: txt(e['esfera']),
      emendaTipo: txt(e['tipo']),
      emendaTitulo: txt(e['titulo']),
      beneficiarioTipo: txt(b['tipo']),
      beneficiarioNome: txt(b['nome']),
      beneficiarioCnpj: txtN(b['cnpj']),
      municipioIbge: m == null ? null : txtN(m['ibge']),
      municipioNome: m == null ? null : txtN(m['nome']),
      uf: m == null ? null : txtN(m['uf']),
      bairro: txtN(j['bairro']),
      area: txt(j['area']),
      objeto: txt(j['objeto']),
      valor: numD(j['valor']),
      valorEmpenhado: numD(j['valorEmpenhado']),
      valorLiquidado: numD(j['valorLiquidado']),
      valorPago: numD(j['valorPago']),
      status: txt(j['status']),
      datas: {for (final k in d.keys) k: txtN(d[k])},
      origem: txt(j['origem']),
      demanda: DemandaRef.de(j['demanda']),
      solicitante: Solicitante.de(j['solicitante']),
      responsavel: PessoaRef.de(j['responsavel']),
      publica: booleano(j['publica']),
      atualizadaEm: lerData(j['updatedAt']),
    );
  }

  DestinacaoResumo comStatus(String novo) => DestinacaoResumo(
    id: id,
    emendaId: emendaId,
    emendaAno: emendaAno,
    emendaEsfera: emendaEsfera,
    emendaTipo: emendaTipo,
    emendaTitulo: emendaTitulo,
    beneficiarioTipo: beneficiarioTipo,
    beneficiarioNome: beneficiarioNome,
    beneficiarioCnpj: beneficiarioCnpj,
    municipioIbge: municipioIbge,
    municipioNome: municipioNome,
    uf: uf,
    bairro: bairro,
    area: area,
    objeto: objeto,
    valor: valor,
    valorEmpenhado: valorEmpenhado,
    valorLiquidado: valorLiquidado,
    valorPago: valorPago,
    status: novo,
    datas: datas,
    origem: origem,
    demanda: demanda,
    solicitante: solicitante,
    responsavel: responsavel,
    publica: publica,
    atualizadaEm: atualizadaEm,
  );
}

class ContadoresDestinacoes {
  final Map<String, int> porStatus;
  final Map<String, double> valorPorStatus;
  const ContadoresDestinacoes({
    this.porStatus = const {},
    this.valorPorStatus = const {},
  });

  factory ContadoresDestinacoes.fromJson(Map<String, dynamic>? j) {
    final p = mapaN(j?['porStatus']) ?? const {};
    final v = mapaN(j?['valorPorStatus']) ?? const {};
    return ContadoresDestinacoes(
      porStatus: {for (final k in p.keys) k: inteiro(p[k])},
      valorPorStatus: {for (final k in v.keys) k: numD(v[k])},
    );
  }
}

class ListaDestinacoes {
  final List<DestinacaoResumo> items;
  final int total;
  final int pagina;
  final int limite;
  final ContadoresDestinacoes contadores;
  const ListaDestinacoes({
    this.items = const [],
    this.total = 0,
    this.pagina = 1,
    this.limite = 25,
    this.contadores = const ContadoresDestinacoes(),
  });

  factory ListaDestinacoes.fromJson(Map<String, dynamic> j) => ListaDestinacoes(
    items: listaMapas(j['items']).map(DestinacaoResumo.fromJson).toList(),
    total: inteiro(j['total']),
    pagina: inteiro(j['page']),
    limite: inteiro(j['limit']),
    contadores: ContadoresDestinacoes.fromJson(mapaN(j['contadores'])),
  );
}
