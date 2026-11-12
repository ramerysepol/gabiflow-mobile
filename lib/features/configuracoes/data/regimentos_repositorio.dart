import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/regimento_modelos.dart';
import 'config_http.dart';

/// Rotas WEB (Bearer): /api/ai/rag/documentos (GET/DELETE ?id=) e
/// /api/ai/rag/upload (POST JSON com o TEXTO — o servidor não lê PDF).
/// Enviar e excluir exigem papel administrador no servidor.
class RegimentosRepositorio {
  RegimentosRepositorio(this._api);
  final ApiClient _api;

  Future<List<DocumentoRegimento>> listar() async {
    final r = await executar(() => _api.get<dynamic>('/api/ai/rag/documentos'));
    final data = corpoOk(r, 'Erro ao carregar documentos')['data'];
    if (data is! List) return const [];
    return [
      for (final d in data)
        if (d is Map) DocumentoRegimento.fromJson(Map<String, dynamic>.from(d)),
    ];
  }

  /// Indexa o documento (gera os trechos e embeddings). Pode levar segundos.
  /// Devolve (trechos gerados, duração em segundos).
  Future<({int trechos, double segundos})> enviar({
    required String nome,
    required String tipo,
    required String descricao,
    required String texto,
  }) async {
    final r = await executar(
      () => _api.post<dynamic>(
        '/api/ai/rag/upload',
        data: {
          'nome': nome.trim(),
          'tipo': tipo,
          'descricao': descricao.trim(),
          'texto': texto.trim(),
        },
        options: Options(receiveTimeout: const Duration(seconds: 150)),
      ),
    );
    final data = corpoOk(r, 'Erro ao enviar o documento')['data'];
    final m = data is Map ? data : const <String, dynamic>{};
    final trechos = m['num_chunks'] is num
        ? (m['num_chunks'] as num).toInt()
        : 0;
    final ms = m['duracao_ms'] is num ? (m['duracao_ms'] as num).toDouble() : 0;
    return (trechos: trechos, segundos: ms / 1000);
  }

  Future<void> excluir(int id) async {
    final r = await executar(
      () => _api.delete<dynamic>(
        '/api/ai/rag/documentos',
        queryParameters: {'id': id},
      ),
    );
    corpoOk(r, 'Erro ao remover o documento');
  }
}
