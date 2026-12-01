import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../media/midia_destino.dart';
import '../network/api_client.dart';
import '../network/friendly_error.dart';

/// Falha ao baixar/abrir um arquivo; [mensagem] ja e' amigavel para SnackBar.
class ArquivoRemotoException implements Exception {
  const ArquivoRemotoException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Arquivo baixado para a pasta temporaria.
class ArquivoBaixado {
  const ArquivoBaixado(this.arquivo, this.nome, this.mime);
  final File arquivo;
  final String nome;
  final String? mime;
  String get caminho => arquivo.path;
}

/// Nome sugerido pelo header Content-Disposition (filename*=UTF-8''x ou
/// filename="x"). Nulo se nao houver. Funcao pura (testavel).
String? nomeDoContentDisposition(String? header) {
  if (header == null || header.isEmpty) return null;
  final ext = RegExp(
    r"filename\*\s*=\s*[^']*'[^']*'([^;]+)",
    caseSensitive: false,
  ).firstMatch(header);
  if (ext != null) {
    try {
      return Uri.decodeComponent(ext.group(1)!.trim());
    } catch (_) {}
  }
  final m = RegExp(
    r'filename\s*=\s*"?([^";]+)"?',
    caseSensitive: false,
  ).firstMatch(header);
  final nome = m?.group(1)?.trim();
  return (nome == null || nome.isEmpty) ? null : nome;
}

/// Baixa arquivos da API do proprio gabinete usando o ApiClient (Bearer e
/// tenant ja vao no interceptor) e grava em arquivo temporario.
///
/// ```dart
/// final f = await ArquivoRemoto(ref.read(apiClientProvider))
///     .baixar('/api/mobile/financeiro/export', query: {'competencia': '2026-11'},
///             nomeSugerido: 'lancamentos.csv');
/// await compartilharArquivo(f); // ou abrirPdf(f)
/// ```
class ArquivoRemoto {
  const ArquivoRemoto(this._client);
  final ApiClient _client;

  /// GET em [caminho] (relativo a API, ex.: `/api/mobile/...`). Lanca
  /// [ArquivoRemotoException] com mensagem amigavel em qualquer falha.
  Future<ArquivoBaixado> baixar(
    String caminho, {
    Map<String, dynamic>? query,
    String? nomeSugerido,
    Duration timeout = const Duration(seconds: 90),
    String objetoFalha = 'o arquivo',
  }) async {
    try {
      final res = await _client.get<List<int>>(
        caminho,
        queryParameters: query,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: timeout,
        ),
      );
      final bytes = res.data;
      if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
        throw ArquivoRemotoException(_motivo(res.statusCode, bytes));
      }
      final mime = res.headers.value('content-type')?.split(';').first.trim();
      final nome = nomeArquivoSeguro(
        nomeDoContentDisposition(res.headers.value('content-disposition')) ??
            nomeSugerido,
        mime: mime,
      );
      final dir = await getTemporaryDirectory();
      final arquivo = File('${dir.path}/$nome');
      await arquivo.writeAsBytes(bytes, flush: true);
      return ArquivoBaixado(arquivo, nome, mime);
    } on ArquivoRemotoException {
      rethrow;
    } catch (e) {
      if (servidorRespondeuComErro(e)) {
        throw ArquivoRemotoException(
          mensagemErroGerarArquivo(e, objeto: objetoFalha),
        );
      }
      throw ArquivoRemotoException(
        'Não foi possível baixar o arquivo: ${mensagemAmigavel(e)}',
      );
    }
  }

  static String _motivo(int? status, List<int>? corpo) {
    if (corpo != null && corpo.isNotEmpty) {
      try {
        final j = jsonDecode(utf8.decode(corpo));
        if (j is Map && j['error'] is String) return j['error'] as String;
      } catch (_) {}
    }
    return 'Não foi possível baixar o arquivo (erro ${status ?? '?'}).';
  }
}
