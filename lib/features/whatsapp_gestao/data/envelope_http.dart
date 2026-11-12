// Interpretacao pura do envelope das rotas web. O ApiClient usa
// validateStatus < 500, entao 4xx chega como resposta normal: aqui vira erro.
import 'gestao_http.dart';

/// Texto de erro do corpo (`error`, `message` ou `mensagem`) ou, sem ele, um
/// texto por status. Nunca devolve o corpo bruto (pode ser HTML).
String mensagemDoCorpo(Object? corpo, int? status) {
  if (corpo is Map) {
    for (final chave in const ['error', 'message', 'mensagem']) {
      final v = corpo[chave];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
  }
  return switch (status) {
    401 => 'Sessão expirada. Entre novamente.',
    403 => 'Você não tem permissão para esta ação.',
    404 => 'Registro não encontrado.',
    final s? when s >= 400 => 'Não foi possível concluir (erro $s).',
    _ => 'Erro desconhecido',
  };
}

/// Valida a resposta e devolve o envelope como mapa.
///  - corpo que nao e' objeto JSON (HTML de proxy, texto, lista) = erro;
///  - status >= 400 ou `success == false` = erro com a mensagem do corpo;
///  - com [aceitaFalha] o chamador le' a falha no proprio envelope: um 4xx sem
///    `success` ganha `success: false`.
Map<String, dynamic> interpretarEnvelope(
  Object? corpo,
  int? status, {
  bool aceitaFalha = false,
}) {
  if (corpo is! Map) {
    if (corpo == null && status != null && status < 400) {
      throw GestaoErro('Resposta vazia do servidor', status: status);
    }
    throw GestaoErro(
      status != null && status >= 400
          ? mensagemDoCorpo(null, status)
          : 'Resposta inesperada do servidor',
      status: status,
    );
  }
  final mapa = corpo.cast<String, dynamic>();
  final falhou = (status != null && status >= 400) || mapa['success'] == false;
  if (!falhou) return mapa;
  if (aceitaFalha) {
    return mapa['success'] == false ? mapa : {...mapa, 'success': false};
  }
  throw GestaoErro(
    mensagemDoCorpo(mapa, status),
    status: status,
    codigo: mapa['code']?.toString(),
  );
}
