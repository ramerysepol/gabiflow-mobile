import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/services/geo_service.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/ufs_config.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/ufs_habilitadas.dart';

/// Municípios oficiais que ainda não têm polígono na malha do IBGE.
/// Qualquer outra divergência entre geometrias e totalMunicipios é erro.
const _semPoligonoEsperado = <String, List<String>>{};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('as 27 UFs têm mapa embutido', () {
    expect(todasAsUfs.length, 27);
    expect(ufsConfig.keys.toSet(), todasAsUfs.toSet());
  });

  test('exceções de polígono são exatamente as registradas', () {
    final atuais = <String, List<String>>{
      for (final e in ufsConfig.entries)
        if (e.value.semPoligono.isNotEmpty) e.key: e.value.semPoligono,
    };
    expect(atuais, _semPoligonoEsperado);
  });

  for (final uf in todasAsUfs) {
    test('malha e mesorregiões de $uf', () async {
      final cfg = getUFConfig(uf);
      expect(cfg.temMapa, isTrue);
      expect(cfg.sigla, uf);

      // Objeto TopoJSON com o nome certo.
      final topo =
          jsonDecode(await rootBundle.loadString(cfg.assetPath))
              as Map<String, dynamic>;
      // BA é o arquivo legado (objeto 'bahia'); as demais usam a sigla.
      final objeto = uf == 'BA' ? 'bahia' : uf.toLowerCase();
      expect((topo['objects'] as Map).keys.toList(), [objeto]);

      // Geometrias x total oficial (+ exceções registradas).
      final feats = await GeoService.instance.getFeatures(
        assetPath: cfg.assetPath,
      );
      final semPoligono = _semPoligonoEsperado[uf] ?? const <String>[];
      expect(feats.length + semPoligono.length, cfg.totalMunicipios);
      expect(feats.map((f) => f.id).toSet().length, feats.length);
      for (final f in feats) {
        expect(f.id.length, 7, reason: 'código IBGE de ${f.nome}');
        expect(f.id.startsWith(_codigoUf[uf]!), isTrue, reason: f.id);
        expect(f.rings, isNotEmpty, reason: f.nome);
        // Todo município do mapa tem nome de mesorregião.
        expect(cfg.getNome(f.id), isNotEmpty, reason: f.id);
      }

      // Mesorregiões: lookup explícito (UFs geradas) sem cair no fallback.
      final codigos = cfg.codigos;
      if (codigos != null) {
        for (final f in feats) {
          expect(codigos.containsKey(f.id), isTrue, reason: '${f.id} sem meso');
        }
        for (final c in semPoligono) {
          expect(codigos.containsKey(c), isTrue, reason: '$c sem meso');
        }
        expect(codigos.length, cfg.totalMunicipios);
        expect(cfg.nomes.keys, containsAll(codigos.values.toSet()));
        expect(cfg.cores.keys, cfg.nomes.keys);
      }

      // Centro e zoom dentro do Brasil e do contorno do estado.
      expect(cfg.center.latitude, inInclusiveRange(-34.0, 6.0));
      expect(cfg.center.longitude, inInclusiveRange(-74.0, -34.0));
      expect(cfg.zoom, inInclusiveRange(4.5, 11.0));
      final bbox = (topo['bbox'] as List).cast<num>();
      expect(cfg.center.longitude, inInclusiveRange(bbox[0], bbox[2]));
      expect(cfg.center.latitude, inInclusiveRange(bbox[1], bbox[3]));
    });
  }

  test('UF desconhecida nunca devolve a Bahia', () {
    final cfg = getUFConfig('XX');
    expect(cfg.temMapa, isFalse);
    expect(cfg.assetPath, isEmpty);
    expect(cfg.sigla, 'XX');
    expect(getUFConfig(null).temMapa, isFalse);
    expect(ufDisponivel('XX'), isFalse);
    expect(ufDisponivel('rj'), isTrue);
  });

  group('resolverUfsHabilitadas', () {
    test('interseção entre servidor e mapas embutidos', () {
      expect(resolverUfsHabilitadas(doServidor: ['BA', 'SP', 'rj', 'ZZ']), {
        'BA',
        'SP',
        'RJ',
      });
    });
    test('sem servidor usa o cache', () {
      expect(resolverUfsHabilitadas(doServidor: [], doCache: ['BA', 'MG']), {
        'BA',
        'MG',
      });
      expect(resolverUfsHabilitadas(doCache: ['RJ']), {'RJ'});
    });
    test('sem servidor e sem cache usa BA e SP', () {
      expect(resolverUfsHabilitadas(), {'BA', 'SP'});
    });
  });
}

const _codigoUf = {
  'AC': '12', 'AL': '27', 'AP': '16', 'AM': '13', 'BA': '29', 'CE': '23',
  'DF': '53', 'ES': '32', 'GO': '52', 'MA': '21', 'MT': '51', 'MS': '50',
  'MG': '31', 'PA': '15', 'PB': '25', 'PR': '41', 'PE': '26', 'PI': '22',
  'RJ': '33', 'RN': '24', 'RS': '43', 'RO': '11', 'RR': '14', 'SC': '42',
  'SP': '35', 'SE': '28', 'TO': '17', //
};
