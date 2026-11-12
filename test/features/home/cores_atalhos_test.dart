import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/acoes_rapidas_catalogo.dart';
import 'package:gabiflow_mobile/features/home/domain/cores_atalhos.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/icones_atalhos.dart';

void main() {
  final ids = [
    for (final s in catalogoAcessoRapido)
      for (final a in s.itens) a.id,
  ];

  test('todo id do catalogo tem cor e icone', () {
    for (final id in ids) {
      expect(coresAtalhos.containsKey(id), isTrue, reason: 'cor de $id');
      expect(iconesAtalhos.containsKey(id), isTrue, reason: 'icone de $id');
    }
  });

  test('nao ha duas cores de identidade iguais entre modulos diferentes', () {
    // Acao e modulo da mesma area compartilham a cor de proposito.
    const mesmaCor = {'acao_municipe', 'acao_demanda'};
    final vistas = <int, String>{};
    for (final id in ids.where((i) => !mesmaCor.contains(i))) {
      final v = corDoAtalho(id).toARGB32();
      expect(vistas[v], isNull, reason: '$id repete ${vistas[v]}');
      vistas[v] = id;
    }
  });
}
