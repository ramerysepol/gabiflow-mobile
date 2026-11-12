/// Leitura do envelope `{success, data}` / `{success:false, error, code}`.
///
/// O ApiClient aceita 4xx como resposta normal, então o erro chega aqui como
/// corpo e precisa ser tratado explicitamente (com o `code` do servidor).
library;

import 'package:dio/dio.dart';

import '../../../../core/services/storage_service.dart';

class MunicipeApiErro implements Exception {
  MunicipeApiErro(this.mensagem, {this.code, this.status});

  final String mensagem;
  final String? code;
  final int? status;

  @override
  String toString() => mensagem;
}

/// Cabeçalhos com o Bearer e o tenant do usuário logado.
Future<Options> opcoesAutenticadas() async {
  final token = await StorageService.getAccessToken();
  final tenantConfig = await StorageService.getTenantConfig();
  final tenantId = tenantConfig?['subdomain'] as String? ?? '';
  return Options(
    headers: {
      if (token != null) 'Authorization': 'Bearer $token',
      'X-Tenant-ID': tenantId,
    },
  );
}

/// Devolve `data` do envelope (Map, List ou o que vier) ou lança [MunicipeApiErro].
Object? desembrulhar(Response<dynamic> resposta) {
  final corpo = resposta.data;
  final status = resposta.statusCode;
  if (corpo is Map<String, dynamic>) {
    if (corpo['success'] == false) {
      throw MunicipeApiErro(
        corpo['error']?.toString() ?? 'Não foi possível concluir a operação.',
        code: corpo['code']?.toString(),
        status: status,
      );
    }
    // 4xx sem `success:false` (ex.: {error: ...}) também é falha.
    if (status != null && status >= 400) {
      throw MunicipeApiErro(
        corpo['error']?.toString() ?? 'Erro $status ao falar com o servidor.',
        code: corpo['code']?.toString(),
        status: status,
      );
    }
    return corpo.containsKey('data') ? corpo['data'] : corpo;
  }
  if (corpo is List) return corpo;
  if (status != null && status >= 400) {
    throw MunicipeApiErro(
      'Erro $status ao falar com o servidor.',
      status: status,
    );
  }
  throw MunicipeApiErro('Resposta inesperada do servidor.', status: status);
}

Map<String, dynamic> desembrulharMapa(Response<dynamic> resposta) {
  final d = desembrulhar(resposta);
  if (d is Map<String, dynamic>) return d;
  throw MunicipeApiErro('Resposta inesperada do servidor.');
}
