// Transporte das telas de gestao: rotas WEB /api/whatsapp/** com Bearer +
// X-Tenant-ID (mesmo esquema da central). Devolve o envelope {success,...}.
import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/friendly_error.dart';
import '../../../core/services/storage_service.dart';
import 'envelope_http.dart';

/// Falha com texto ja pronto para o usuario (vem do campo `error` da rota).
class GestaoErro implements Exception {
  const GestaoErro(this.mensagem, {this.status, this.codigo});
  final String mensagem;
  final int? status;
  final String? codigo;
  @override
  String toString() => mensagem;
}

String textoErro(Object e) =>
    e is GestaoErro ? e.mensagem : mensagemAmigavel(e);

class GestaoHttp {
  GestaoHttp(this._api);
  final ApiClient _api;

  Future<(Options, String)> _auth() async {
    final token = await StorageService.getAccessToken();
    final tenant = await StorageService.getTenantConfig();
    final sub = tenant?['subdomain'] as String? ?? '';
    return (
      Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'X-Tenant-ID': sub,
        },
      ),
      sub,
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool aceitaFalha = false,
  }) async {
    final (opts, _) = await _auth();
    final r = await _api.get<dynamic>(
      path,
      queryParameters: query,
      options: opts,
    );
    return interpretarEnvelope(r.data, r.statusCode, aceitaFalha: aceitaFalha);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Object? corpo, {
    bool aceitaFalha = false,
  }) async {
    final (opts, _) = await _auth();
    final r = await _api.post<dynamic>(path, data: corpo, options: opts);
    return interpretarEnvelope(r.data, r.statusCode, aceitaFalha: aceitaFalha);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Object corpo, {
    bool aceitaFalha = false,
  }) async {
    final (opts, _) = await _auth();
    final r = await _api.put<dynamic>(path, data: corpo, options: opts);
    return interpretarEnvelope(r.data, r.statusCode, aceitaFalha: aceitaFalha);
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Object corpo, {
    bool aceitaFalha = false,
  }) async {
    final (opts, _) = await _auth();
    final r = await _api.patch<dynamic>(path, data: corpo, options: opts);
    return interpretarEnvelope(r.data, r.statusCode, aceitaFalha: aceitaFalha);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Object? corpo,
    Map<String, dynamic>? query,
    bool aceitaFalha = false,
  }) async {
    final (opts, _) = await _auth();
    final r = await _api.delete<dynamic>(
      path,
      data: corpo,
      queryParameters: query,
      options: opts,
    );
    return interpretarEnvelope(r.data, r.statusCode, aceitaFalha: aceitaFalha);
  }
}

/// `data` do envelope como mapa (vazio se nao for objeto).
Map<String, dynamic> dadosDe(Map<String, dynamic> envelope) {
  final d = envelope['data'];
  return d is Map ? d.cast<String, dynamic>() : <String, dynamic>{};
}
