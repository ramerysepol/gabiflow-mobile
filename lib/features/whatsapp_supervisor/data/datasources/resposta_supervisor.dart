// Interpretacao pura das respostas do painel do supervisor. O ApiClient usa
// validateStatus < 500: 4xx chega como resposta normal e precisa virar erro.
import '../../../demands/data/datasources/erro_api.dart';

/// Texto de erro do corpo (`error`, `message` ou `mensagem`) ou um padrao por
/// status. Nunca devolve o corpo bruto (pode ser HTML).
String mensagemErroSupervisor(Object? corpo, int? status) {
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

/// `data` do envelope como mapa; status >= 400, `success == false` ou corpo
/// que nao e' objeto JSON viram [ErroApi].
Map<String, dynamic> dadosDaResposta(Object? corpo, int? status) {
  final erroHttp = status != null && status >= 400;
  if (corpo is! Map) {
    throw ErroApi(
      erroHttp
          ? mensagemErroSupervisor(null, status)
          : 'Resposta inesperada do servidor',
      status: status,
    );
  }
  if (erroHttp || corpo['success'] == false) {
    throw ErroApi(
      mensagemErroSupervisor(corpo, status),
      status: status,
      codigo: corpo['code']?.toString(),
    );
  }
  final d = corpo['data'];
  return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
}

/// Data no formato `yyyy-MM-dd` (data local escolhida), sem hora nem fuso: o
/// servidor compara com timestamp sem fuso e um ISO UTC deslocaria 3 h.
String dataParaApi(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
