// Tratamento comum das respostas. O ApiClient usa validateStatus < 500, entao
// 4xx chega como resposta normal: aqui vira ErroApi com a mensagem do servidor.
// Nunca inclui corpo enviado (senhas) na mensagem.
import 'package:dio/dio.dart';

import '../../demands/data/datasources/erro_api.dart';

/// Devolve o corpo se a resposta for 2xx; senao lanca [ErroApi].
dynamic corpoOuErro(Response<dynamic> r) {
  final status = r.statusCode ?? 0;
  final d = r.data;
  if (status >= 200 && status < 300 && !(d is Map && d['success'] == false)) {
    // Texto solto (ex.: pagina de proxy/redirect) nao e' resposta da API.
    if (d is String && d.trim().isNotEmpty) {
      throw ErroApi('Resposta inesperada do servidor.', status: status);
    }
    return d;
  }
  var msg = '';
  String? codigo;
  if (d is Map) {
    msg = '${d['error'] ?? d['message'] ?? d['mensagem'] ?? ''}'.trim();
    codigo = d['code']?.toString();
    final detalhe = _primeiroErroZod(d['details']);
    if (detalhe != null) msg = detalhe;
  }
  if (msg.isEmpty) {
    msg = switch (status) {
      401 => 'Sessão expirada. Entre novamente.',
      403 => 'Você não tem permissão para esta ação.',
      404 => 'Registro não encontrado.',
      _ => 'Não foi possível concluir (erro $status).',
    };
  }
  throw ErroApi(msg, status: status, codigo: codigo);
}

/// Extrai {success,data} quando houver envelope; senao devolve o proprio corpo.
dynamic desembrulhar(dynamic corpo) =>
    corpo is Map && corpo.containsKey('data') && corpo['success'] == true
    ? corpo['data']
    : corpo;

/// Primeira mensagem de validacao no formato zod `{campo:{_errors:[msg]}}`.
String? _primeiroErroZod(Object? v) {
  if (v is Map) {
    final e = v['_errors'];
    if (e is List && e.isNotEmpty && e.first is String) {
      return e.first as String;
    }
    for (final x in v.values) {
      final r = _primeiroErroZod(x);
      if (r != null) return r;
    }
  }
  return null;
}
