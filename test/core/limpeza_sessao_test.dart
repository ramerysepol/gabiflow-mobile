import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/services/limpeza_sessao.dart';
import 'package:gabiflow_mobile/core/theme/aparencia_resolvida.dart';
import 'package:gabiflow_mobile/core/theme/design_tokens.dart';
import 'package:gabiflow_mobile/core/theme/preferencias_aparencia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('resolverAparencia: nulo/ausente = padrão', () {
    test('null', () {
      final r = resolverAparencia(null);
      expect(r.modo, ThemeMode.system);
      expect(r.cor, isNull);
      expect(r.preferencias, PreferenciasAparencia.padrao);
    });
    test('mapa parcial não herda nada', () {
      final r = resolverAparencia({'displayMode': 'dark'});
      expect(r.modo, ThemeMode.dark);
      expect(r.cor, isNull);
      expect(r.preferencias, PreferenciasAparencia.padrao);
    });
    test('mapa completo', () {
      final r = resolverAparencia({
        'displayMode': 'light',
        'primaryColor': '#112233',
        'density': 'compact',
        'radius': 'pill',
        'fontSize': 'large',
      });
      expect(r.modo, ThemeMode.light);
      expect(r.cor, const Color(0xFF112233));
      expect(r.preferencias.densidade, DensidadeApp.compact);
      expect(r.preferencias.fonte, FonteApp.large);
    });
  });

  test('cor padrão: do gabinete, senão a semente', () {
    expect(
      corPadraoDoGabinete({'cor_gabinete': '#AABBCC'}),
      const Color(0xFFAABBCC),
    );
    expect(corPadraoDoGabinete(null), AppColors.defaultSeed);
    expect(corPadraoDoGabinete({'cor_gabinete': null}), AppColors.defaultSeed);
  });

  group('limpeza no logout', () {
    test('reconhece as chaves do usuário', () {
      expect(LimpezaSessao.ehChaveDoUsuario('theme_mode'), isTrue);
      expect(LimpezaSessao.ehChaveDoUsuario('aparencia_density'), isTrue);
      expect(LimpezaSessao.ehChaveDoUsuario('demandas_recentes_tag'), isTrue);
      expect(LimpezaSessao.ehChaveDoUsuario('central_audios_ouvidos'), isTrue);
      expect(
        LimpezaSessao.ehChaveDoUsuario('eleitoral_showcase_seen'),
        isFalse,
      );
    });

    test('apaga do aparelho e roda ganchos de memória', () async {
      SharedPreferences.setMockInitialValues({
        'theme_mode': 'dark',
        'aparencia_density': 'compact',
        'aparencia_radius': 'pill',
        'aparencia_fontSize': 'large',
        'demandas_recentes_responsavel': '["Ana"]',
        'central_audios_ouvidos': ['u1'],
        'acao_social_local_atendimento': 'UBS',
        'eleitoral_showcase_seen': true,
      });
      var rodou = false;
      LimpezaSessao.registrarGancho(() => rodou = true);
      await LimpezaSessao.limparPreferenciasDoUsuario();
      final p = await SharedPreferences.getInstance();
      expect(p.getKeys(), {'eleitoral_showcase_seen'});
      expect(rodou, isTrue);
    });
  });
}
