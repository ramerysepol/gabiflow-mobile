// Base HTTP do Legislativo: envelope {success,data|error,code}.
// O ApiClient usa validateStatus < 500, entao 4xx chega como RESPOSTA (nao
// excecao) e 5xx como DioException; os dois caminhos viram [ErroLegislativo].

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/friendly_error.dart';

const baseLegislativo = '/api/mobile/legislativo';

/// Tempos de recebimento das operacoes longas (a API leva ate 120 s / 300 s).
const timeoutOperacaoLonga = Duration(seconds: 130);
const timeoutSincronizacao = Duration(seconds: 310);

class ErroLegislativo implements Exception {
  const ErroLegislativo(this.mensagem, {this.status, this.codigo});
  final String mensagem;
  final int? status;
  final String? codigo;

  @override
  String toString() => mensagem;
}

/// Mensagem pronta para a tela (do servidor quando houver, senao amigavel).
String mensagemDeErro(Object e) =>
    e is ErroLegislativo ? e.mensagem : mensagemAmigavel(e);

/// Regra única das operações longas (sincronizar, briefing, importar-link,
/// reimportar, sincronizar proposição): timeout de recebimento ou resposta
/// 502/504/524 do proxy (Cloudflare/nginx, em geral com HTML) significam que o
/// servidor continua trabalhando, e não que a operação falhou.
bool servidorContinuaTrabalhando(Object e) {
  if (e is ErroLegislativo) return _statusDoProxy.contains(e.status);
  if (e is! DioException) return false;
  if (e.type == DioExceptionType.receiveTimeout) return true;
  return _statusDoProxy.contains(e.response?.statusCode);
}

const _statusDoProxy = {502, 504, 524};

class LegislativoHttp {
  const LegislativoHttp(this._api);
  final ApiClient _api;

  Future<Object?> get(String caminho, {Map<String, dynamic>? query}) =>
      _executar(() => _api.get<Object>(caminho, queryParameters: query));

  Future<Object?> post(String caminho, {Object? corpo, Duration? timeout}) =>
      _executar(
        () => _api.post<Object>(
          caminho,
          data: corpo ?? <String, dynamic>{},
          options: timeout == null ? null : Options(receiveTimeout: timeout),
        ),
      );

  Future<Object?> patch(String caminho, {Object? corpo}) => _executar(
    () => _api.patch<Object>(caminho, data: corpo ?? <String, dynamic>{}),
  );

  Future<Object?> put(String caminho, {Object? corpo}) => _executar(
    () => _api.put<Object>(caminho, data: corpo ?? <String, dynamic>{}),
  );

  Future<Object?> delete(String caminho) =>
      _executar(() => _api.delete<Object>(caminho));

  Future<Object?> _executar(Future<Response<Object>> Function() f) async {
    try {
      return _desembrulhar(await f());
    } on DioException catch (e) {
      final erro = _doCorpo(e.response?.data, e.response?.statusCode);
      if (erro != null) throw erro;
      rethrow;
    }
  }

  Object? _desembrulhar(Response<Object> r) {
    final corpo = r.data;
    final status = r.statusCode ?? 0;
    final erro = _doCorpo(corpo, status);
    if (erro != null) throw erro;
    if (status >= 400) {
      throw ErroLegislativo(
        'Não foi possível concluir (erro $status).',
        status: status,
      );
    }
    return corpo is Map ? corpo['data'] : null;
  }

  ErroLegislativo? _doCorpo(Object? corpo, int? status) {
    if (corpo is Map && corpo['success'] == false) {
      final msg = corpo['error']?.toString();
      return ErroLegislativo(
        (msg == null || msg.isEmpty) ? 'Erro desconhecido' : msg,
        status: status,
        codigo: corpo['code']?.toString(),
      );
    }
    return null;
  }
}
