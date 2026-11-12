import 'package:dio/dio.dart';

import '../../../../../core/network/friendly_error.dart';

/// Mensagem do backend (Exception lançada pelo datasource) ou amigável.
String erroTexto(Object e) {
  if (e is Exception && e is! DioException) {
    return e.toString().replaceFirst('Exception: ', '');
  }
  return mensagemAmigavel(e);
}
