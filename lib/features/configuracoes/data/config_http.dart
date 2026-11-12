import 'package:dio/dio.dart';

import '../../../core/network/friendly_error.dart';
import 'erro_servidor.dart';

/// Erro com mensagem pronta para mostrar ao usuário.
class ConfigErro implements Exception {
  ConfigErro(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

const _sessao = 'Sessão expirada. Entre novamente para continuar.';

/// Garante sucesso (2xx e `success != false`) e devolve o corpo JSON.
///
/// As rotas web respondem 307/HTML quando o token venceu e variam o formato
/// (`error`, `message`, `details`): qualquer resposta que não seja um objeto
/// JSON vira "sessão expirada"; 4xx mostra a mensagem do servidor.
Map<String, dynamic> corpoOk(Response<dynamic> r, String padrao) {
  final d = r.data;
  final status = r.statusCode ?? 0;
  if (status == 401) throw ConfigErro(_sessao);
  if (d is! Map) {
    throw ConfigErro(status == 403 ? 'Sem permissão para esta ação.' : _sessao);
  }
  final corpo = Map<String, dynamic>.from(d);
  if (status >= 400 || corpo['success'] == false) {
    final msg = corpo['error'] ?? corpo['message'];
    if (msg is String && msg.isNotEmpty) throw ConfigErro(msg);
    throw ConfigErro(status == 403 ? 'Sem permissão para esta ação.' : padrao);
  }
  return corpo;
}

/// Executa a chamada convertendo falhas de rede em mensagem amigável.
Future<Response<dynamic>> executar(
  Future<Response<dynamic>> Function() chamada,
) async {
  try {
    return await chamada();
  } on DioException catch (e) {
    final code = e.response?.statusCode ?? 0;
    // Erro do servidor (5xx) com texto próprio: preserva a explicação.
    if (e.type == DioExceptionType.badResponse && code >= 500) {
      throw ConfigErro(mensagemDeFalha(e));
    }
    // HTML no lugar de JSON (redirecionamento ao login) = sessão vencida.
    if (e.type == DioExceptionType.badResponse && code > 0 && code < 500) {
      throw ConfigErro(_sessao);
    }
    throw ConfigErro(mensagemAmigavel(e));
  }
}
