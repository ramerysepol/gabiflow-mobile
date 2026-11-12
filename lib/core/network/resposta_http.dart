/// Reconhecimento de respostas especiais do servidor. Funções puras, com
/// teste, usadas pelo AuthInterceptor.
library;

import 'dart:convert';

const _statusRedirecionamento = {301, 302, 303, 307, 308};

bool _caminhoDeApi(String caminho) =>
    caminho.startsWith('/api/') || caminho.contains('/api/');

bool _pareceHtml(Object? corpo) {
  if (corpo is! String) return false;
  final inicio = corpo.trimLeft().toLowerCase();
  return inicio.startsWith('<!doctype') || inicio.startsWith('<html');
}

/// Decide se a resposta significa "sessão expirada" mesmo sem ser um 401:
/// - 401 (sempre);
/// - 301/302/303/307/308 apontando para /auth/login;
/// - o Dio já seguiu o redirect e a URL final é /auth/login;
/// - corpo HTML numa chamada a /api/* que esperava JSON.
///
/// Respostas JSON normais e downloads binários ([esperavaJson] falso) não
/// são tocados pela regra do HTML.
bool respostaIndicaSessaoExpirada({
  required int? statusCode,
  required String caminhoRequisicao,
  Uri? urlFinal,
  String? location,
  Object? corpo,
  bool esperavaJson = true,
}) {
  if (statusCode == 401) return true;
  if (!_caminhoDeApi(caminhoRequisicao)) return false;
  // Erro 5xx (proxy fora do ar servindo HTML) não é sessão expirada.
  if (statusCode != null && statusCode >= 500) return false;
  if (statusCode != null &&
      _statusRedirecionamento.contains(statusCode) &&
      (location ?? '').contains('/auth/login')) {
    return true;
  }
  if (urlFinal != null &&
      urlFinal.path.contains('/auth/login') &&
      !caminhoRequisicao.contains('/auth/login')) {
    return true;
  }
  return esperavaJson && _pareceHtml(corpo);
}

Map<String, dynamic>? _comoMapa(Object? corpo) {
  if (corpo is Map) return corpo.cast<String, dynamic>();
  if (corpo is String && corpo.trimLeft().startsWith('{')) {
    try {
      final d = jsonDecode(corpo);
      if (d is Map) return d.cast<String, dynamic>();
    } catch (_) {}
  }
  return null;
}

/// 403 com `code == 'FEATURE_DISABLED'` (módulo desligado para o gabinete).
bool respostaIndicaModuloDesativado(int? statusCode, Object? corpo) {
  if (statusCode != 403) return false;
  return _comoMapa(corpo)?['code'] == 'FEATURE_DISABLED';
}

/// Evita laço/rajada: permite uma ação por [janela]. Guarda o último disparo.
class LimitadorDeRajada {
  LimitadorDeRajada(this.janela, {DateTime Function()? agora})
    : _agora = agora ?? DateTime.now;

  final Duration janela;
  final DateTime Function() _agora;
  DateTime? _ultimo;

  bool permitir() {
    final t = _agora();
    final u = _ultimo;
    if (u != null && t.difference(u) < janela) return false;
    _ultimo = t;
    return true;
  }
}
