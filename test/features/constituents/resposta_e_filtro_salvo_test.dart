import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/datasources/municipe_ferramentas_datasource.dart';
import 'package:gabiflow_mobile/features/constituents/data/datasources/resposta_municipe.dart';

Response<dynamic> _r(int status, Object? corpo) => Response(
  requestOptions: RequestOptions(path: '/x'),
  statusCode: status,
  data: corpo,
);

void main() {
  test('salvar filtro reenvia a descrição existente', () {
    expect(
      corpoSalvarFiltro(' A ', const [], 'da web')['description'],
      'da web',
    );
    expect(
      corpoSalvarFiltro('A', const [], null).containsKey('description'),
      isFalse,
    );
    expect(
      corpoSalvarFiltro('A', const [], '').containsKey('description'),
      isFalse,
    );
  });

  group('desembrulhar', () {
    test('4xx com objeto sem success:false é erro', () {
      expect(
        () => desembrulhar(_r(404, {'error': 'Não encontrado'})),
        throwsA(isA<MunicipeApiErro>()),
      );
      expect(
        () => desembrulhar(_r(403, <String, dynamic>{})),
        throwsA(isA<MunicipeApiErro>()),
      );
    });
    test('200 devolve data', () {
      expect(
        desembrulhar(
          _r(200, {
            'success': true,
            'data': {'a': 1},
          }),
        ),
        {'a': 1},
      );
    });
  });
}
