import 'package:dio/dio.dart';

/// Erro de API com status HTTP e código do backend (ex.: EMAIL_IN_USE).
class ErroApi implements Exception {
  final String mensagem;
  final int? status;
  final String? codigo;

  /// Chave `details` do corpo de erro (ex.: `{existente: {...}}` no 409).
  final Object? detalhes;
  const ErroApi(this.mensagem, {this.status, this.codigo, this.detalhes});

  @override
  String toString() => mensagem;

  /// Converte DioException com corpo {success:false,error,code}; repassa o resto.
  static Object traduzir(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['success'] == false) {
        return ErroApi(
          d['error']?.toString() ?? 'Erro desconhecido',
          status: e.response?.statusCode,
          codigo: d['code']?.toString(),
          detalhes: d['details'],
        );
      }
    }
    return e;
  }
}
