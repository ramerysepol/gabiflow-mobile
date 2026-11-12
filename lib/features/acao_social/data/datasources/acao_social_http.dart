// Auxiliares HTTP do modulo Acao Social para as rotas de gestao.
// O ApiClient nao lanca em 4xx (validateStatus < 500): sempre desembrulhar.

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/media/midia_destino.dart';
import '../../../../core/services/storage_service.dart';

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

/// Mensagem do corpo (`error`, `message` ou `mensagem`) ou [padrao].
String mensagemDoCorpoAcao(Object? corpo, String padrao) {
  if (corpo is Map) {
    for (final chave in const ['error', 'message', 'mensagem']) {
      final v = corpo[chave];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
  }
  return padrao;
}

/// Retorna `data` de {success:true,data} ou lanca com a mensagem do servidor.
/// Status >= 400, corpo que nao e' objeto JSON ou `success != true` = erro.
/// Respostas sem `data` (ex.: DELETE) devolvem nulo.
dynamic dadosDaResposta(Object? corpo, int? status, String contexto) {
  if (corpo is! Map) {
    throw Exception(
      status != null && status >= 400
          ? 'Falha ao $contexto (erro $status)'
          : 'Resposta inesperada ao $contexto',
    );
  }
  if ((status != null && status >= 400) || corpo['success'] != true) {
    throw Exception(mensagemDoCorpoAcao(corpo, 'Falha ao $contexto'));
  }
  return corpo['data'];
}

dynamic extrairDados(Response<dynamic> r, String contexto) =>
    dadosDaResposta(r.data, r.statusCode, contexto);

/// Interpreta o corpo de uma resposta binaria de erro ({error}).
String motivoDeBytes(int? status, List<int>? bytes) {
  if (bytes != null && bytes.isNotEmpty) {
    try {
      final j = jsonDecode(utf8.decode(bytes));
      if (j is Map && j['error'] is String) return j['error'] as String;
    } catch (_) {}
  }
  return 'Não foi possível baixar o arquivo (erro ${status ?? '?'}).';
}

/// Grava a resposta binaria em arquivo temporario.
Future<ArquivoBaixado> gravarTemporario(
  Response<List<int>> r,
  String nomePadrao,
) async {
  final bytes = r.data;
  if (r.statusCode != 200 || bytes == null || bytes.isEmpty) {
    throw ArquivoRemotoException(motivoDeBytes(r.statusCode, bytes));
  }
  final mime = r.headers.value('content-type')?.split(';').first.trim();
  final nome = nomeArquivoSeguro(
    nomeDoContentDisposition(r.headers.value('content-disposition')) ??
        nomePadrao,
    mime: mime,
  );
  final dir = await getTemporaryDirectory();
  final arquivo = File('${dir.path}/$nome');
  await arquivo.writeAsBytes(bytes, flush: true);
  return ArquivoBaixado(arquivo, nome, mime);
}
