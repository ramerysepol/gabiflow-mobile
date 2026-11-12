import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/destinacao_detalhe_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/destinacao_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/painel_modelos.dart';

Map<String, dynamic> _destinacao() => {
  'id': 7,
  'emendaId': 2,
  'emenda': {
    'ano': 2026,
    'esfera': 'federal',
    'tipo': 'individual',
    'titulo': 'Emenda 2026',
  },
  'beneficiario': {
    'tipo': 'entidade',
    'nome': 'Associação X',
    'cnpj': '12.345.678/0001-90',
  },
  'municipio': {'ibge': '2927408', 'nome': 'Salvador', 'uf': 'BA'},
  'bairro': 'Centro',
  'area': 'saude',
  'objeto': 'Ambulância',
  'valor': '150000.50',
  'valorEmpenhado': '0',
  'valorLiquidado': 0,
  'valorPago': '1000',
  'status': 'indicada',
  'datas': {'solicitacao': '2026-03-01', 'indicacao': null},
  'origem': 'demanda',
  'demanda': {'id': 3, 'protocolo': 'D-3', 'titulo': 'Ambulância'},
  'solicitante': {
    'tipo': 'eleitor',
    'id': 5,
    'nome': 'Maria',
    'telefone': '71999991234',
  },
  'responsavel': {'id': 1, 'nome': 'João'},
  'publica': true,
  'updatedAt': '2026-11-05T10:00:00Z',
};

void main() {
  test('DestinacaoResumo lê NUMERIC como texto e objetos aninhados', () {
    final d = DestinacaoResumo.fromJson(_destinacao());
    expect(d.valor, 150000.5);
    expect(d.valorPago, 1000);
    expect(d.municipioUf, 'Salvador/BA');
    expect(d.demanda?.protocolo, 'D-3');
    expect(d.solicitante?.telefone, '71999991234');
    expect(d.responsavel?.nome, 'João');
    expect(d.publica, isTrue);
    expect(d.datas['solicitacao'], '2026-03-01');
    expect(d.datas['indicacao'], isNull);
  });

  test('DestinacaoResumo sem município/demanda/solicitante', () {
    final j = _destinacao()
      ..['municipio'] = null
      ..['demanda'] = null
      ..['solicitante'] = null
      ..['responsavel'] = null;
    final d = DestinacaoResumo.fromJson(j);
    expect(d.municipioUf, isNull);
    expect(d.demanda, isNull);
    expect(d.solicitante, isNull);
    expect(d.responsavel, isNull);
  });

  test('DestinacaoDetalhe ordena eventos do mais novo para o mais antigo', () {
    final j = _destinacao()
      ..['eventos'] = [
        {
          'id': 1,
          'tipo': 'criada',
          'descricao': 'a',
          'createdAt': '2026-01-01T00:00:00Z',
        },
        {
          'id': 2,
          'tipo': 'status',
          'descricao': 'b',
          'createdAt': '2026-02-01T00:00:00Z',
        },
      ]
      ..['documentos'] = [
        {
          'id': 9,
          'tipo': 'foto',
          'nomeOriginal': 'a.jpg',
          'mime': 'image/jpeg',
          'tamanho': 10,
          'publico': true,
          'url': '/api/mobile/emendas/destinacoes/7/documentos/9',
        },
      ]
      ..['prazos'] = [
        {
          'id': 4,
          'emendaId': 2,
          'destinacaoId': 7,
          'tipo': 'indicacao',
          'descricao': 'x',
          'data': '2026-12-01',
          'diasRestantes': 20,
          'alertarDias': 7,
          'concluido': false,
        },
      ]
      ..['lancamentos'] = [
        {
          'id': 1,
          'descricao': 'Frete',
          'valor': '50.5',
          'status': 'pago',
          'competencia': '2026-11',
        },
      ];
    final d = DestinacaoDetalhe.fromJson(j);
    expect(d.eventos.map((e) => e.id), [2, 1]);
    expect(d.documentos.single.ehImagem, isTrue);
    expect(d.prazos.single.destinacaoId, 7);
    expect(d.lancamentos.single.valor, 50.5);
  });

  test('comentário longo vira textoExtra; aviso mostra a mensagem', () {
    final c = EventoEmenda.fromJson({
      'id': 1,
      'tipo': 'comentario',
      'descricao': 'Comentou',
      'dados': {'texto': 'texto completo'},
    });
    expect(c.textoExtra, 'texto completo');
    final a = EventoEmenda.fromJson({
      'id': 2,
      'tipo': 'aviso_enviado',
      'descricao': 'Aviso',
      'dados': {'mensagem': 'Olá'},
    });
    expect(a.textoExtra, 'Olá');
  });

  test('ListaDestinacoes lê contadores', () {
    final l = ListaDestinacoes.fromJson({
      'items': [_destinacao()],
      'total': 31,
      'page': 1,
      'limit': 25,
      'contadores': {
        'porStatus': {'indicada': 3},
        'valorPorStatus': {'indicada': '1500.5'},
      },
    });
    expect(l.items, hasLength(1));
    expect(l.total, 31);
    expect(l.contadores.porStatus['indicada'], 3);
    expect(l.contadores.valorPorStatus['indicada'], 1500.5);
  });

  test('KpisEmendas, mapa e opções', () {
    final k = KpisEmendas.fromJson({
      'valorTotal': '1000',
      'destinado': '600',
      'empenhado': 0,
      'pago': '100',
      'saldo': '400',
      'qtdEmendas': 2,
      'qtdDestinacoes': 5,
      'porArea': [
        {'area': 'saude', 'valor': '600', 'qtd': 5},
      ],
      'porStatus': [
        {'status': 'paga', 'valor': '100', 'qtd': 1},
      ],
      'prazosProximos': <Map<String, dynamic>>[],
    });
    expect(k.saldo, 400);
    expect(k.porArea.single.area, 'saude');
    expect(k.porStatus.single.qtd, 1);

    final m = MapaEmendas.fromJson({
      'totalValor': 10,
      'municipios': [
        {
          'ibge': '1',
          'nome': 'A',
          'uf': 'BA',
          'valor': '10',
          'qtd': 1,
          'percentual': 100,
        },
      ],
    });
    expect(m.municipios.single.valor, 10);

    final o = OpcoesEmendas.fromJson({
      'anos': [2026, 2025],
      'responsaveis': [
        {'id': 1, 'nome': 'Ana'},
      ],
      'municipiosRecentes': [
        {'ibge': '2927408', 'nome': 'Salvador', 'uf': 'BA'},
        {'ibge': '', 'nome': 'x'},
      ],
      'entidadesRecentes': [
        {'nome': 'Assoc', 'cnpj': null, 'tipo': 'entidade'},
      ],
      'emendasAbertas': [
        {
          'id': 1,
          'ano': 2026,
          'esfera': 'federal',
          'tipo': 'individual',
          'titulo': 'E',
          'valorTotal': '100',
          'saldo': '40',
        },
      ],
    });
    expect(o.anos, [2026, 2025]);
    expect(o.municipiosRecentes, hasLength(1));
    expect(o.emendasAbertas.single.saldo, 40);
  });

  test('PreviaAviso e RadarResumo', () {
    final p = PreviaAviso.fromJson({
      'mensagem': 'Olá',
      'destinatarios': [
        {'nome': 'Maria', 'telefone': '7199', 'tipo': 'eleitor'},
      ],
    });
    expect(p.destinatarios.single.nome, 'Maria');
    final r = RadarResumo.fromJson({
      'escopo': 'bairros',
      'parametros': {'municipioNome': 'Salvador'},
      'alertas': [
        {'tipo': 'deserto_entrega', 'titulo': 'T', 'detalhe': 'D'},
      ],
      'avisos': ['a'],
    });
    expect(r.municipioNome, 'Salvador');
    expect(r.alertas.single.tipo, 'deserto_entrega');
  });
}
