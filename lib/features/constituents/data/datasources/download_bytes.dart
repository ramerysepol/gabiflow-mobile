/// POST que devolve um arquivo (bytes), gravado em arquivo temporário.
/// O utilitário de lib/core só faz GET, por isso o POST fica aqui.
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/media/midia_destino.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/friendly_error.dart';
import 'resposta_municipe.dart';

Future<ArquivoBaixado> postarEBaixar(
  ApiClient api,
  String caminho,
  Map<String, dynamic> corpo, {
  required String nomeSugerido,
  Duration timeout = const Duration(minutes: 3),
}) async {
  try {
    final base = await opcoesAutenticadas();
    final res = await api.post<List<int>>(
      caminho,
      data: corpo,
      options: Options(
        headers: base.headers,
        responseType: ResponseType.bytes,
        receiveTimeout: timeout,
        contentType: 'application/json',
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
    throw ArquivoRemotoException(
      'Não foi possível gerar o arquivo: ${mensagemAmigavel(e)}',
    );
  }
}

String _motivo(int? status, List<int>? corpo) {
  if (corpo != null && corpo.isNotEmpty) {
    try {
      final j = jsonDecode(utf8.decode(corpo));
      if (j is Map && j['error'] is String) return j['error'] as String;
    } catch (_) {}
  }
  if (status == 403) return 'Você não tem permissão para esta operação.';
  if (status == 404) return 'Nenhum registro encontrado para os filtros.';
  return 'Não foi possível gerar o arquivo (erro ${status ?? '?'}).';
}
