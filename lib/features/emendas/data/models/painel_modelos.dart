// Modelos do Painel: KPIs, mapa por município, radar resumido, opções e prévia
// do aviso por WhatsApp.

import 'destinacao_detalhe_modelos.dart';
import 'leitura.dart';

class ItemArea {
  final String area;
  final double valor;
  final int qtd;
  const ItemArea(this.area, this.valor, this.qtd);
}

class ItemStatus {
  final String status;
  final double valor;
  final int qtd;
  const ItemStatus(this.status, this.valor, this.qtd);
}

class KpisEmendas {
  final double valorTotal;
  final double destinado;
  final double empenhado;
  final double liquidado;
  final double pago;
  final double saldo;
  final int qtdEmendas;
  final int qtdDestinacoes;
  final List<ItemArea> porArea;
  final List<ItemStatus> porStatus;
  final List<PrazoEmenda> prazosProximos;

  const KpisEmendas({
    this.valorTotal = 0,
    this.destinado = 0,
    this.empenhado = 0,
    this.liquidado = 0,
    this.pago = 0,
    this.saldo = 0,
    this.qtdEmendas = 0,
    this.qtdDestinacoes = 0,
    this.porArea = const [],
    this.porStatus = const [],
    this.prazosProximos = const [],
  });

  factory KpisEmendas.fromJson(Map<String, dynamic> j) => KpisEmendas(
    valorTotal: numD(j['valorTotal']),
    destinado: numD(j['destinado']),
    empenhado: numD(j['empenhado']),
    liquidado: numD(j['liquidado']),
    pago: numD(j['pago']),
    saldo: numD(j['saldo']),
    qtdEmendas: inteiro(j['qtdEmendas']),
    qtdDestinacoes: inteiro(j['qtdDestinacoes']),
    porArea: [
      for (final e in listaMapas(j['porArea']))
        ItemArea(txt(e['area']), numD(e['valor']), inteiro(e['qtd'])),
    ],
    porStatus: [
      for (final e in listaMapas(j['porStatus']))
        ItemStatus(txt(e['status']), numD(e['valor']), inteiro(e['qtd'])),
    ],
    prazosProximos: listaMapas(
      j['prazosProximos'],
    ).map(PrazoEmenda.fromJson).toList(),
  );
}

class MunicipioMapa {
  final String ibge;
  final String nome;
  final String? uf;
  final double valor;
  final int qtd;
  final double percentual;

  /// Quantidade de destinações por status (porStatus do servidor).
  final Map<String, int> porStatus;
  const MunicipioMapa({
    required this.ibge,
    required this.nome,
    this.uf,
    required this.valor,
    required this.qtd,
    required this.percentual,
    this.porStatus = const {},
  });
}

/// Destinação com coordenada (feature Point do GeoJSON `pontos`).
class PontoMapa {
  final int id;
  final double latitude;
  final double longitude;
  final String objeto;
  final String beneficiario;
  final double valor;
  final String status;
  const PontoMapa({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.objeto,
    required this.beneficiario,
    required this.valor,
    required this.status,
  });

  /// Feature GeoJSON; null se a coordenada for inválida.
  static PontoMapa? deFeature(Map<String, dynamic> f) {
    final coords = (mapaN(f['geometry'])?['coordinates']);
    if (coords is! List || coords.length < 2) return null;
    final lng = numD(coords[0]);
    final lat = numD(coords[1]);
    if (lat == 0 && lng == 0) return null;
    final p = mapaN(f['properties']) ?? const <String, dynamic>{};
    return PontoMapa(
      id: inteiro(p['id']),
      latitude: lat,
      longitude: lng,
      objeto: txt(p['objeto']),
      beneficiario: txt(p['beneficiario']),
      valor: numD(p['valor']),
      status: txt(p['status']),
    );
  }
}

class MapaEmendas {
  final List<MunicipioMapa> municipios;
  final List<PontoMapa> pontos;
  final double totalValor;
  const MapaEmendas({
    this.municipios = const [],
    this.pontos = const [],
    this.totalValor = 0,
  });

  factory MapaEmendas.fromJson(Map<String, dynamic> j) => MapaEmendas(
    totalValor: numD(j['totalValor']),
    pontos: [
      for (final f in listaMapas(mapaN(j['pontos'])?['features']))
        ?PontoMapa.deFeature(f),
    ],
    municipios: [
      for (final m in listaMapas(j['municipios']))
        MunicipioMapa(
          ibge: txt(m['ibge']),
          nome: txt(m['nome']),
          uf: txtN(m['uf']),
          valor: numD(m['valor']),
          qtd: inteiro(m['qtd']),
          percentual: numD(m['percentual']),
          porStatus: {
            for (final e in (mapaN(m['porStatus']) ?? const {}).entries)
              e.key: inteiro(e.value),
          },
        ),
    ],
  );
}

class AlertaRadar {
  final String tipo;
  final String titulo;
  final String detalhe;
  const AlertaRadar(this.tipo, this.titulo, this.detalhe);
}

class RadarResumo {
  final String escopo;
  final String? municipioNome;
  final List<AlertaRadar> alertas;
  final List<String> avisos;
  const RadarResumo({
    this.escopo = 'municipios',
    this.municipioNome,
    this.alertas = const [],
    this.avisos = const [],
  });

  factory RadarResumo.fromJson(Map<String, dynamic> j) => RadarResumo(
    escopo: txt(j['escopo']),
    municipioNome: txtN(mapaN(j['parametros'])?['municipioNome']),
    alertas: [
      for (final a in listaMapas(j['alertas']))
        AlertaRadar(txt(a['tipo']), txt(a['titulo']), txt(a['detalhe'])),
    ],
    avisos: listaTextos(j['avisos']),
  );
}

class EmendaAbertaEnvelope {
  final int id;
  final int ano;
  final String esfera;
  final String tipo;
  final String titulo;
  final double valorTotal;
  final double saldo;
  const EmendaAbertaEnvelope({
    required this.id,
    required this.ano,
    required this.esfera,
    required this.tipo,
    required this.titulo,
    required this.valorTotal,
    required this.saldo,
  });
}

class EntidadeRecente {
  final String nome;
  final String? cnpj;
  final String tipo;
  const EntidadeRecente(this.nome, this.cnpj, this.tipo);
}

class MunicipioOpcao {
  final String ibge;
  final String nome;
  final String? uf;
  const MunicipioOpcao(this.ibge, this.nome, this.uf);
}

class OpcoesEmendas {
  final List<int> anos;
  final List<PessoaOpcao> responsaveis;
  final List<MunicipioOpcao> municipiosRecentes;
  final List<EntidadeRecente> entidadesRecentes;
  final List<EmendaAbertaEnvelope> emendasAbertas;
  const OpcoesEmendas({
    this.anos = const [],
    this.responsaveis = const [],
    this.municipiosRecentes = const [],
    this.entidadesRecentes = const [],
    this.emendasAbertas = const [],
  });

  factory OpcoesEmendas.fromJson(Map<String, dynamic> j) => OpcoesEmendas(
    anos: [for (final a in (j['anos'] as List? ?? const [])) inteiro(a)],
    responsaveis: [
      for (final r in listaMapas(j['responsaveis']))
        PessoaOpcao(inteiro(r['id']), txt(r['nome'])),
    ],
    municipiosRecentes: [
      for (final m in listaMapas(j['municipiosRecentes']))
        if (txt(m['ibge']).isNotEmpty)
          MunicipioOpcao(txt(m['ibge']), txt(m['nome']), txtN(m['uf'])),
    ],
    entidadesRecentes: [
      for (final e in listaMapas(j['entidadesRecentes']))
        EntidadeRecente(txt(e['nome']), txtN(e['cnpj']), txt(e['tipo'])),
    ],
    emendasAbertas: [
      for (final e in listaMapas(j['emendasAbertas']))
        EmendaAbertaEnvelope(
          id: inteiro(e['id']),
          ano: inteiro(e['ano']),
          esfera: txt(e['esfera']),
          tipo: txt(e['tipo']),
          titulo: txt(e['titulo']),
          valorTotal: numD(e['valorTotal']),
          saldo: numD(e['saldo']),
        ),
    ],
  );
}

class PessoaOpcao {
  final int id;
  final String nome;
  const PessoaOpcao(this.id, this.nome);
}

class DestinatarioAviso {
  final String nome;
  final String telefone;
  final String tipo;
  const DestinatarioAviso(this.nome, this.telefone, this.tipo);
}

class PreviaAviso {
  final String mensagem;
  final List<DestinatarioAviso> destinatarios;
  const PreviaAviso(this.mensagem, this.destinatarios);

  factory PreviaAviso.fromJson(Map<String, dynamic> j) =>
      PreviaAviso(txt(j['mensagem']), [
        for (final d in listaMapas(j['destinatarios']))
          DestinatarioAviso(txt(d['nome']), txt(d['telefone']), txt(d['tipo'])),
      ]);
}
