import 'dart:convert';

import 'package:dio/dio.dart';

/// Converte exceções técnicas em uma frase curta e humana para SnackBars e
/// telas de erro. Nunca mostrar `$e`/`e.toString()` direto ao usuário — um
/// DioException de 522 vira um "tijolo" técnico ilegível (visto em produção
/// na queda do servidor de 02/09/2026).
String mensagemAmigavel(Object erro) {
  if (erro is DioException) {
    switch (erro.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'A conexão demorou demais. Verifique sua internet e tente de novo.';
      case DioExceptionType.connectionError:
        return 'Sem conexão com a internet.';
      case DioExceptionType.badCertificate:
        return 'Falha de segurança na conexão. Tente novamente.';
      case DioExceptionType.cancel:
        return 'Operação cancelada.';
      case DioExceptionType.badResponse:
        final code = erro.response?.statusCode ?? 0;
        if (code >= 500) {
          return 'O servidor está indisponível no momento. Tente de novo em instantes.';
        }
        if (code == 401 || code == 403) {
          return 'Acesso não autorizado. Entre novamente.';
        }
        if (code == 429) {
          return 'Muitas tentativas seguidas. Aguarde um pouco.';
        }
        // 4xx com mensagem legível vinda do backend (ex.: {error: '...'}).
        final data = erro.response?.data;
        if (data is Map) {
          final msg = data['error'] ?? data['message'];
          if (msg is String && msg.trim().isNotEmpty && msg.length <= 200) {
            return msg;
          }
        }
        return 'Não foi possível concluir (erro $code).';
      case DioExceptionType.unknown:
        return 'Falha de rede. Verifique sua internet e tente novamente.';
    }
  }
  return 'Algo deu errado. Tente novamente.';
}

/// Falha de transporte (rede/socket/timeout) que vale UMA nova tentativa
/// imediata — típico ao voltar do background com o socket keep-alive morto.
bool ehFalhaTransiente(Object erro) {
  if (erro is! DioException) return false;
  switch (erro.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      return true;
    case DioExceptionType.transformTimeout:
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.badResponse:
      return false;
  }
}

/// Resposta 5xx em que o SERVIDOR respondeu com um `error` próprio (o
/// servidor está no ar, a operação é que falhou). O corpo pode vir como
/// Map ou como bytes/texto (responseType bytes); decodifica antes de decidir.
bool servidorRespondeuComErro(Object erro) {
  if (erro is! DioException || erro.type != DioExceptionType.badResponse) {
    return false;
  }
  if ((erro.response?.statusCode ?? 0) < 500) return false;
  var d = erro.response?.data;
  try {
    if (d is List<int>) d = utf8.decode(d);
    if (d is String) d = jsonDecode(d);
  } catch (_) {
    return false;
  }
  if (d is! Map) return false;
  final msg = d['error'] ?? d['message'];
  return msg is String && msg.trim().isNotEmpty;
}

/// Mensagem para falha ao gerar/baixar um arquivo ([objeto] ex.: "o PDF").
/// "Servidor indisponível" fica só para falha real de conexão/timeout/5xx
/// sem resposta própria do servidor.
String mensagemErroGerarArquivo(Object erro, {String objeto = 'o PDF'}) {
  if (servidorRespondeuComErro(erro)) {
    return 'Não foi possível gerar $objeto agora. Tente de novo em instantes.';
  }
  return mensagemAmigavel(erro);
}
