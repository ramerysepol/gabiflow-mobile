import 'dart:convert';

import 'json_ler.dart';

/// Mensagem do corpo de erro do servidor: `{error}` (save, [id], clarify),
/// `{details}` (ai/proposicoes, motor) ou `{message}`. Nulo se não houver
/// texto legível (HTML de proxy, corpo vazio).
String? mensagemDoServidor(Object? corpo) {
  final c = corpo is String ? _json(corpo) : corpo;
  if (c is! Map) return null;
  final m = texto(c['error']) ?? texto(c['details']) ?? texto(c['message']);
  if (m == null || m.length > 300 || m.startsWith('<')) return null;
  return m;
}

Object? _json(String s) {
  try {
    return jsonDecode(s);
  } catch (_) {
    return null;
  }
}

/// Regra única das operações longas do módulo (gerar proposição leve, salvar):
/// timeout de recebimento ou 502/504/524 do proxy = o servidor continua
/// trabalhando e o resultado pode já existir.
bool statusIndicaServidorContinua(int? status) =>
    status == 502 || status == 504 || status == 524;
