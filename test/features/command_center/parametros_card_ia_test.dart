import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/command_center/data/datasources/ia_remote_datasource.dart';

void main() {
  test('cards do hub sempre enviam a UF do contexto', () {
    expect(parametrosCardIa('123', 2022, 'SP'), {
      'sequencial': '123',
      'ano': 2022,
      'uf': 'SP',
    });
  });
}
