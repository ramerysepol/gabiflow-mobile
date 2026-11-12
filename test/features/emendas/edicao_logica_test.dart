import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/edicao_logica.dart';

const _orig = EdicaoDestinacao(
  objeto: 'Reforma da quadra',
  valor: 1000,
  bairro: 'Centro',
  observacoes: '',
  convenio: '',
);

void main() {
  test('sem mudanças o corpo é vazio', () {
    expect(corpoDaEdicao(_orig, _orig), isEmpty);
  });

  test('envia só o que mudou; campo esvaziado vira null', () {
    final c = corpoDaEdicao(
      _orig,
      const EdicaoDestinacao(
        objeto: 'Reforma da quadra',
        valor: 1200.5,
        bairro: '  ',
        observacoes: 'urgente',
      ),
    );
    expect(c, {'valor': 1200.5, 'bairro': null, 'observacoes': 'urgente'});
  });

  test('validarEdicao', () {
    expect(
      validarEdicao(const EdicaoDestinacao(objeto: 'ab', valor: 0)).keys,
      containsAll(['objeto', 'valor']),
    );
    expect(validarEdicao(_orig), isEmpty);
  });
}
