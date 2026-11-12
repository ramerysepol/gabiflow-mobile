import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/friendly_error.dart';

/// Texto de erro legível que o servidor mandou no corpo (`error` ou
/// `message`), aceitando objeto já decodificado ou JSON em texto/bytes.
/// HTML, vazio ou ilegível = nulo (cai na mensagem genérica).
String? mensagemDoServidor(dynamic corpo) {
  var d = corpo;
  try {
    if (d is List<int>) d = utf8.decode(d);
    if (d is String) {
      final t = d.trimLeft();
      if (!t.startsWith('{')) return null;
      d = jsonDecode(t);
    }
  } catch (_) {
    return null;
  }
  if (d is! Map) return null;
  final msg = d['error'] ?? d['message'];
  if (msg is! String) return null;
  final texto = msg.trim();
  if (texto.isEmpty || texto.length > 300 || texto.contains('<')) return null;
  return texto;
}

/// Mensagem para uma falha de chamada: o texto do servidor quando houver
/// (ex.: 503 "Estrutura de IA ainda não sincronizada"); senão a amigável.
String mensagemDeFalha(DioException e) =>
    mensagemDoServidor(e.response?.data) ?? mensagemAmigavel(e);
