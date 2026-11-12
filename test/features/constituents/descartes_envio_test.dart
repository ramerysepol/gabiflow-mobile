import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/domain/descartes_envio.dart';

void main() {
  test('descartes: leitura e resumo', () {
    final d = DescartesEnvio.fromJson({
      'inexistentes': 0,
      'excluidos': 1,
      'sem_telefone': 2,
      'telefone_repetido': 0,
      'optout': 1,
      'total': 4,
    });
    expect(d.total, 4);
    expect(d.resumo, contains('4 munícipes ficaram de fora'));
    expect(d.resumo, contains('2 sem telefone válido'));
    expect(avisoPosEnvio(10, d), startsWith('Envio iniciado para 10.'));
  });

  test('sem descartes (null) não avisa', () {
    final d = DescartesEnvio.fromJson(null);
    expect(d.vazio, isTrue);
    expect(avisoPosEnvio(5, d), isNull);
  });

  test('NO_RECIPIENTS usa details.ids_descartados', () {
    final e = erroDoEnvio({
      'success': false,
      'error': 'x',
      'code': 'NO_RECIPIENTS',
      'details': {
        'ids_descartados': {'sem_telefone': 3, 'total': 3},
      },
    });
    expect(e.mensagem, contains('3 sem telefone válido'));
    expect(e.descartes!.total, 3);
  });

  test('TOO_MANY_RECIPIENTS usa total e limite', () {
    final e = erroDoEnvio({
      'success': false,
      'code': 'TOO_MANY_RECIPIENTS',
      'details': {'total': 1500, 'limite': 1000},
    });
    expect(e.mensagem, contains('1500'));
    expect(e.mensagem, contains('1000'));
  });

  test('erro comum mantém a mensagem', () {
    expect(erroDoEnvio({'error': 'Falhou'}).mensagem, 'Falhou');
  });
}
