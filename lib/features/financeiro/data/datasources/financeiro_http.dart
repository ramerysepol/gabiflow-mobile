import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/json_util.dart';
import 'erro_financeiro.dart';

const baseFinanceiro = '/api/mobile/financeiro';

/// Chamadas JSON do modulo: desembrulha `{success, data}` e lanca
/// [ErroFinanceiro] nos 4xx (o ApiClient aceita status < 500 sem lancar).
class FinanceiroHttp {
  FinanceiroHttp(this._api);

  final ApiClient _api;

  dynamic _dados(Response<dynamic> r) {
    final corpo = r.data;
    if (corpo is Map && corpo['success'] == true) return corpo['data'];
    final erro = ErroFinanceiro.mapaDe(corpo);
    if (erro != null) throw ErroFinanceiro.deCorpo(erro, r.statusCode);
    throw ErroFinanceiro('Resposta inesperada do servidor (${r.statusCode}).');
  }

  Future<dynamic> get(String caminho, {Map<String, dynamic>? query}) async =>
      _dados(
        await _api.get<dynamic>(
          '$baseFinanceiro$caminho',
          queryParameters: query,
        ),
      );

  /// [espera] amplia o tempo de resposta (ex.: fechar mes gera PDF; CEAP).
  Future<dynamic> post(
    String caminho, {
    Object? corpo,
    Duration? espera,
  }) async => _dados(
    await _api.post<dynamic>(
      '$baseFinanceiro$caminho',
      data: corpo,
      options: espera == null ? null : Options(receiveTimeout: espera),
    ),
  );

  Future<dynamic> put(String caminho, {Object? corpo}) async =>
      _dados(await _api.put<dynamic>('$baseFinanceiro$caminho', data: corpo));

  Future<dynamic> patch(String caminho, {Object? corpo}) async =>
      _dados(await _api.patch<dynamic>('$baseFinanceiro$caminho', data: corpo));

  Future<dynamic> delete(String caminho) async =>
      _dados(await _api.delete<dynamic>('$baseFinanceiro$caminho'));

  Future<Map<String, dynamic>> obj(Future<dynamic> f) async => mapa(await f);

  Future<List<Map<String, dynamic>>> lista(Future<dynamic> f) async =>
      listaMapas(await f);
}
