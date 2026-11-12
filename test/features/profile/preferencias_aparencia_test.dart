import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/theme/design_tokens.dart';
import 'package:gabiflow_mobile/core/theme/preferencias_aparencia.dart';
import 'package:gabiflow_mobile/features/profile/domain/aparencia_modelo.dart';

void main() {
  test('leitura do servidor: ausente ou inválido = sem preferência', () {
    final p = PreferenciasAparencia.deMapa({'density': 'x', 'radius': 'pill'});
    expect(p.densidade, isNull);
    expect(p.raio, RaioApp.pill);
    expect(p.fonte, isNull);
    expect(PreferenciasAparencia.deMapa({}), PreferenciasAparencia.padrao);
  });

  test('escala de texto: sem preferência não mexe; com preferência limita', () {
    expect(escalaTexto(1.3, null), 1.3);
    expect(escalaTexto(1.0, FonteApp.small), closeTo(0.9, 1e-9));
    expect(escalaTexto(1.0, FonteApp.large), closeTo(1.15, 1e-9));
    expect(escalaTexto(1.3, FonteApp.large), escalaTextoMaxima);
    expect(escalaTexto(0.8, FonteApp.small), escalaTextoMinima);
  });

  test('raio: padrão e arredondado não mudam; reto zera; pílula tem teto', () {
    expect(raioAjustado(14, null), 14);
    expect(raioAjustado(14, RaioApp.rounded), 14);
    expect(raioAjustado(14, RaioApp.sharp), 0);
    expect(raioAjustado(14, RaioApp.soft), closeTo(6.3, 1e-9));
    expect(raioAjustado(24, RaioApp.pill), 28);
    expect(raioAjustado(AppRadius.full, RaioApp.sharp), AppRadius.full);
  });

  test('densidade: confortável = padrão do app', () {
    expect(densidadeVisual(null), isNull);
    expect(densidadeVisual(DensidadeApp.comfortable), isNull);
    expect(densidadeVisual(DensidadeApp.compact)!.vertical, lessThan(0));
    expect(densidadeVisual(DensidadeApp.spacious)!.vertical, greaterThan(0));
  });

  test('corpo do PUT leva densidade, raio e fonte (parcial)', () {
    expect(
      corpoAparencia(
        densidade: DensidadeApp.spacious,
        raio: RaioApp.soft,
        fonte: FonteApp.large,
      ),
      {
        'appearance': {
          'density': 'spacious',
          'radius': 'soft',
          'fontSize': 'large',
        },
      },
    );
    expect(corpoAparencia(raio: RaioApp.pill), {
      'appearance': {'radius': 'pill'},
    });
  });
}
