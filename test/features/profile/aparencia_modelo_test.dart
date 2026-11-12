import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/theme/modo_tema_provider.dart';
import 'package:gabiflow_mobile/features/profile/domain/aparencia_modelo.dart';

void main() {
  test('modo salvo vira ThemeMode e o padrão segue o sistema', () {
    expect(modoDeTextoSalvo('light'), ThemeMode.light);
    expect(modoDeTextoSalvo('dark'), ThemeMode.dark);
    expect(modoDeTextoSalvo('system'), ThemeMode.system);
    expect(modoDeTextoSalvo(null), ThemeMode.system);
    expect(modoDeTextoSalvo('lixo'), ThemeMode.system);
    expect(textoDeModo(ThemeMode.dark), 'dark');
  });
  test('8 temas com hex válido e busca por id/hex', () {
    expect(temasDeCor.length, 8);
    expect(temaPorId('violet')!.hex, '#8B5CF6');
    expect(temaPorHex('#f43f5e')!.id, 'rose');
    expect(temaPorHex('#000000'), isNull);
    expect(temaPorId('blue')!.cor, const Color(0xFF3B82F6));
  });
  test('corpo do PUT envia id e cor juntos, só o que mudou', () {
    expect(corpoAparencia(modo: ThemeMode.dark), {
      'appearance': {'displayMode': 'dark'},
    });
    expect(corpoAparencia(tema: temaPorId('emerald')), {
      'appearance': {'colorThemeId': 'emerald', 'primaryColor': '#10B981'},
    });
  });
}
