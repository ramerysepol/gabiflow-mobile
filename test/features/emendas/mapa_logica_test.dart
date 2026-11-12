import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/painel_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/domain/erro_detalhes.dart';
import 'package:gabiflow_mobile/features/emendas/domain/mapa_logica.dart';
import 'package:latlong2/latlong.dart';

MunicipioMapa _m(String ibge, String? uf, double v) => MunicipioMapa(
  ibge: ibge,
  nome: ibge,
  uf: uf,
  valor: v,
  qtd: 1,
  percentual: 0,
);

void main() {
  test('UF dominante por valor e filtro da UF', () {
    final l = [
      _m('1', 'BA', 10),
      _m('2', 'SP', 50),
      _m('3', 'SP', 5),
      _m('4', null, 1),
    ];
    expect(ufDominante(l), 'SP');
    expect(ufDominante(const []), 'BA');
    expect(ufDominante(const [], padrao: 'sp'), 'SP');
    expect(municipiosDaUf(l, 'SP').map((m) => m.ibge), ['2', '3', '4']);
  });

  test('opacidade logarítmica e legenda crescente', () {
    expect(opacidadeValor(0, 100), 0.15);
    expect(opacidadeValor(100, 100), closeTo(1.0, 1e-9));
    expect(opacidadeValor(10, 100), lessThan(opacidadeValor(50, 100)));
    final f = faixasLegenda(1000);
    expect(f.length, 4);
    expect(f.last.ate, 1000);
    expect(f.first.ate, lessThan(f.last.ate));
    expect(faixasLegenda(0), isEmpty);
  });

  test('ponto no polígono', () {
    final q = [
      const LatLng(0, 0),
      const LatLng(0, 2),
      const LatLng(2, 2),
      const LatLng(2, 0),
    ];
    expect(pontoNoPoligono(const LatLng(1, 1), q), isTrue);
    expect(pontoNoPoligono(const LatLng(3, 1), q), isFalse);
  });

  test('link da Mesa por município', () {
    expect(
      linkMesaMunicipio('2927408', ano: 2026),
      '/home/emendas/destinacoes?ano=2026&municipioIbge=2927408',
    );
    expect(
      linkMesa({'area': 'saude'}, esfera: 'federal'),
      '/home/emendas/destinacoes?esfera=federal&area=saude',
    );
  });

  test('pontos GeoJSON do mapa', () {
    final m = MapaEmendas.fromJson({
      'municipios': [
        {
          'ibge': '1',
          'valor': 5,
          'qtd': 1,
          'porStatus': {'paga': 1},
        },
      ],
      'pontos': {
        'features': [
          {
            'geometry': {
              'coordinates': [-38.5, -12.9],
            },
            'properties': {'id': 7, 'valor': 3, 'objeto': 'x'},
          },
          {
            'geometry': {'coordinates': <Object>[]},
          },
        ],
      },
    });
    expect(m.pontos.length, 1);
    expect(m.pontos.first.latitude, -12.9);
    expect(m.municipios.first.porStatus['paga'], 1);
  });

  test('saldo insuficiente com details e fallback', () {
    final e = ErroApiDetalhes.deCorpo({
      'error': 'Saldo',
      'code': 'SALDO_INSUFICIENTE',
      'details': {'valor': 1500, 'saldo': 1000, 'excedente': 500},
    }, 409);
    final t = textoSaldoInsuficiente(e);
    expect(t, contains('R\$ 1.000,00'));
    expect(t, contains('R\$ 500,00'));
    expect(
      textoSaldoInsuficiente(const ErroApiDetalhes('Saldo curto')),
      'Saldo curto',
    );
  });

  test('recusa de arquivo na API de Emendas', () {
    expect(
      ErroApiDetalhes.deCorpo({
        'error': 'x',
        'code': 'TOO_LARGE',
        'details': {'limiteBytes': 26214400},
      }, 413).mensagem,
      'Arquivo acima de 25 MB',
    );
    expect(
      ErroApiDetalhes.deCorpo({
        'error': 'x',
        'code': 'VALIDATION',
        'details': {'campo': 'arquivo', 'motivo': 'ARQUIVO_VAZIO'},
      }, 400).mensagem,
      'Arquivo vazio',
    );
  });
}
