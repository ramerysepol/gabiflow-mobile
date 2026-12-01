import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/network/friendly_error.dart';

DioException _resp(int code, Object? data) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: code, data: data),
  );
}

void main() {
  const esperado =
      'Não foi possível gerar o PDF agora. Tente de novo em instantes.';
  test('500 com JSON em bytes não vira "servidor indisponível"', () {
    final bytes = utf8.encode(
      '{"success":false,"error":"Erro ao gerar PDF do documento"}',
    );
    expect(mensagemErroGerarArquivo(_resp(500, bytes)), esperado);
  });
  test('500 com Map também', () {
    expect(
      mensagemErroGerarArquivo(_resp(500, {'success': false, 'error': 'x'})),
      esperado,
    );
  });
  test('500 sem corpo útil segue indisponível', () {
    expect(
      mensagemErroGerarArquivo(_resp(502, utf8.encode('<html>bad</html>'))),
      contains('indisponível'),
    );
  });
  test('timeout continua sendo falha de conexão', () {
    final e = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionTimeout,
    );
    expect(mensagemErroGerarArquivo(e), contains('demorou'));
  });
}
