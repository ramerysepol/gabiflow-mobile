// Rotas do módulo Documentos que o app ainda não tinha. Geração, gravação e
// PDF reutilizam DocumentosDataSource (features/demands).
//
//  * Lista/detalhe/editar/excluir -> /api/mobile/documents[/:id]
//  * Corpo do texto -> POST /api/mobile/documents/corrigir-texto
//  * Campos curtos  -> POST /api/ai/correct-portuguese (rota web)

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../demands/data/datasources/erro_api.dart';
import 'documento_modelos.dart';

const limitePaginaDocumentos = 20;

class DocumentosGeralDataSource {
  DocumentosGeralDataSource(this._api);
  final ApiClient _api;

  /// Corpo JSON ou ErroApi (4xx chegam como resposta normal: validateStatus<500).
  Map<String, dynamic> _corpo(Response<Map<String, dynamic>> r) {
    final b = r.data;
    final status = r.statusCode ?? 0;
    if (b == null) throw ErroApi('Resposta vazia do servidor', status: status);
    if (status >= 400 || b['success'] == false) {
      throw ErroApi(
        (b['error'] ?? b['message'] ?? 'Erro desconhecido').toString(),
        status: status,
        codigo: b['code']?.toString(),
      );
    }
    return b;
  }

  Future<T> _tratar<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  List<DocumentoLinha> _linhas(dynamic l) => l is List
      ? [
          for (final e in l)
            if (e is Map) DocumentoLinha.fromJson(Map<String, dynamic>.from(e)),
        ]
      : const [];

  Future<PaginaDocumentos> listar({
    required int pagina,
    String busca = '',
    String? tipo,
    int? demandaId,
    int? eleitorId,
  }) => _tratar(() async {
    final r = await _api.get<Map<String, dynamic>>(
      '/api/mobile/documents',
      queryParameters: {
        'page': pagina,
        'limit': limitePaginaDocumentos,
        if (busca.trim().isNotEmpty)
          'search': busca.trim().length > 100
              ? busca.trim().substring(0, 100)
              : busca.trim(),
        if (tipo != null) 'tipo': tipo,
        if (demandaId != null) 'demandId': demandaId,
        if (eleitorId != null) 'constituentId': eleitorId,
      },
    );
    final d = _corpo(r)['data'];
    if (d is! Map) throw const ErroApi('Resposta inesperada do servidor');
    return PaginaDocumentos(_linhas(d['items']), temMais: d['hasMore'] == true);
  });

  Future<DocumentoDetalhe> detalhe(int id) => _tratar(() async {
    final r = await _api.get<Map<String, dynamic>>('/api/mobile/documents/$id');
    final d = _corpo(r)['data'];
    if (d is! Map) throw const ErroApi('Resposta inesperada do servidor');
    return DocumentoDetalhe.fromJson(Map<String, dynamic>.from(d));
  });

  Future<void> editar(int id, Map<String, dynamic> corpo) => _tratar(() async {
    final r = await _api.patch<Map<String, dynamic>>(
      '/api/mobile/documents/$id',
      data: corpo,
    );
    _corpo(r);
  });

  Future<void> excluir(int id) => _tratar(() async {
    final r = await _api.delete<Map<String, dynamic>>(
      '/api/mobile/documents/$id',
    );
    _corpo(r);
  });

  /// Corrige o português do texto inteiro (uma chamada; a IA pode demorar).
  Future<String> corrigirTexto(String texto) => _tratar(() async {
    final r = await _api.post<Map<String, dynamic>>(
      '/api/mobile/documents/corrigir-texto',
      data: {'texto': texto},
      options: Options(receiveTimeout: const Duration(seconds: 150)),
    );
    final d = _corpo(r)['data'];
    if (d is! Map) throw const ErroApi('Resposta inesperada do servidor');
    return (d['texto'] ?? texto).toString();
  });

  /// Campos curtos do formulário (rota web, como na web).
  Future<String> corrigirPortugues(String texto) => _tratar(() async {
    final r = await _api.post<Map<String, dynamic>>(
      '/api/ai/correct-portuguese',
      data: {'text': texto},
    );
    return (_corpo(r)['correctedText'] ?? texto).toString();
  });
}
