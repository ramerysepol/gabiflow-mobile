import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/financeiro/data/datasources/erro_financeiro.dart';

DioException _erro(int status, Map<String, dynamic> corpo) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
    data: corpo,
  ),
  type: DioExceptionType.badResponse,
);

void main() {
  test('409 TETO_EXCEDIDO traz os dados em details', () {
    final e = ErroFinanceiro.de(
      _erro(409, {
        'success': false,
        'error': 'Excede o teto',
        'code': 'TETO_EXCEDIDO',
        'details': {
          'limite': 500,
          'acumulado': 400,
          'excedente': 100,
          'nivel': 'rubrica',
          'nome': 'Combustível',
        },
      }),
    );
    expect(e.ehTetoExcedido, isTrue);
    expect(e.status, 409);
    expect(e.dadosTeto!.excedente, 100);
    expect(e.dadosTeto!.nome, 'Combustível');
  });

  test('409 MES_FECHADO e COMPROVANTE_OBRIGATORIO', () {
    final mes = ErroFinanceiro.deCorpo({
      'success': false,
      'error': 'Mês fechado',
      'code': 'MES_FECHADO',
      'details': {'competencia': '2026-10-01'},
    }, 409);
    expect(mes.ehMesFechado, isTrue);
    expect(mes.competenciaFechada, '2026-10-01');
    expect(mes.dadosTeto, isNull);

    final comp = ErroFinanceiro.deCorpo({
      'success': false,
      'error': 'Anexe o comprovante',
      'code': 'COMPROVANTE_OBRIGATORIO',
    }, 409);
    expect(comp.ehComprovanteObrigatorio, isTrue);
    expect(comp.details, isEmpty);
  });

  test('erro sem corpo conhecido vira mensagem amigável', () {
    final e = ErroFinanceiro.de(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionError,
      ),
    );
    expect(e.mensagem, 'Sem conexão com a internet.');
    expect(
      ErroFinanceiro.de(const ErroFinanceiro('já pronto')).mensagem,
      'já pronto',
    );
  });
}
