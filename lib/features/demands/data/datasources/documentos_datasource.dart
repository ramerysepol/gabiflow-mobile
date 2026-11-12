// /api/mobile/documents — gerar com IA, salvar, listar por demanda e PDF.

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/storage_service.dart';
import '../models/documento_model.dart';
import 'erro_api.dart';

class DocumentosDataSource {
  DocumentosDataSource(this._api);

  final ApiClient _api;
  static const _base = '/api/mobile/documents';

  Future<Options> _auth({ResponseType? tipo, Duration? espera}) async {
    final token = await StorageService.getAccessToken();
    final tenant = await StorageService.getTenantConfig();
    return Options(
      responseType: tipo,
      receiveTimeout: espera,
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'X-Tenant-ID': tenant?['subdomain'] as String? ?? '',
      },
    );
  }

  Map<String, dynamic> _obj(Map<String, dynamic>? body) {
    if (body == null) throw Exception('Resposta vazia do servidor');
    if (body['success'] == false) {
      throw ErroApi(
        body['error']?.toString() ?? 'Erro desconhecido',
        codigo: body['code']?.toString(),
      );
    }
    final d = body['data'];
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return Map<String, dynamic>.from(d);
  }

  /// Gera o texto com IA (não grava). Pode levar até ~60 s.
  Future<DocumentoGerado> gerar(Map<String, dynamic> corpo) async {
    try {
      final r = await _api.post<Map<String, dynamic>>(
        '$_base/gerar',
        data: corpo,
        options: await _auth(espera: const Duration(seconds: 90)),
      );
      return DocumentoGerado.fromJson(_obj(r.data));
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Future<DocumentoSalvo> salvar(Map<String, dynamic> corpo) async {
    try {
      final r = await _api.post<Map<String, dynamic>>(
        _base,
        data: corpo,
        options: await _auth(),
      );
      return DocumentoSalvo.fromJson(_obj(r.data));
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Future<List<DocumentoResumo>> listarDaDemanda(int demandaId) async {
    try {
      final r = await _api.get<Map<String, dynamic>>(
        _base,
        queryParameters: {'demandId': demandaId, 'limit': 50},
        options: await _auth(),
      );
      final itens = _obj(r.data)['items'];
      if (itens is! List) return const [];
      return [
        for (final e in itens)
          if (e is Map) DocumentoResumo.fromJson(Map<String, dynamic>.from(e)),
      ];
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Future<Uint8List> baixarPdf(int id) async {
    final r = await _api.get<List<int>>(
      '$_base/$id/pdf',
      options: await _auth(tipo: ResponseType.bytes),
    );
    return Uint8List.fromList(r.data ?? const []);
  }
}
