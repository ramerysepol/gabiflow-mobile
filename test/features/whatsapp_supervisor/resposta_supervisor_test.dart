import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/erro_api.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/datasources/resposta_supervisor.dart';

void main() {
  test('4xx com {error} sem success vira ErroApi (item 10)', () {
    expect(
      () => dadosDaResposta({'error': 'Sem acesso'}, 403),
      throwsA(
        isA<ErroApi>()
            .having((e) => e.mensagem, 'mensagem', 'Sem acesso')
            .having((e) => e.status, 'status', 403),
      ),
    );
  });
  test('corpo que nao e JSON vira ErroApi', () {
    expect(
      () => dadosDaResposta('<html></html>', 200),
      throwsA(isA<ErroApi>()),
    );
    expect(() => dadosDaResposta(null, 502), throwsA(isA<ErroApi>()));
  });
  test('sucesso devolve data', () {
    expect(
      dadosDaResposta({
        'success': true,
        'data': {'a': 1},
      }, 200),
      {'a': 1},
    );
  });
  test('datas da auditoria vao como yyyy-MM-dd (item 13)', () {
    expect(dataParaApi(DateTime(2026, 11, 3, 23, 59, 59)), '2026-11-03');
    expect(dataParaApi(DateTime(2026, 1, 9)), '2026-01-09');
  });
}
