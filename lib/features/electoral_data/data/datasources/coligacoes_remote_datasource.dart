import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/coligacoes_hierarquia_model.dart';

/// Árvore de coligações e PDF (endpoints /api/mobile/eleitoral/coligacoes/*).
class ColigacoesRemoteDatasource {
  const ColigacoesRemoteDatasource(this._client);

  final ApiClient _client;

  Map<String, dynamic> _params({
    required int ano,
    required String estado,
    required String cargo,
    String municipio = '',
    String subcoligacao = '',
  }) => {
    'ano': ano,
    'estado': estado,
    'cargo': cargo,
    if (municipio.isNotEmpty) 'municipio': municipio,
    if (subcoligacao.isNotEmpty) 'subcoligacao': subcoligacao,
  };

  Future<HierarquiaColigacoesModel> getHierarquia({
    required int ano,
    required String estado,
    required String cargo,
    String municipio = '',
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/coligacoes/hierarquia',
      queryParameters: _params(
        ano: ano,
        estado: estado,
        cargo: cargo,
        municipio: municipio,
      ),
    );
    final json = res.data;
    if (json == null) throw Exception('Resposta vazia do servidor');
    if (json['success'] != true) {
      throw Exception(json['error'] ?? 'Erro desconhecido');
    }
    return HierarquiaColigacoesModel.fromJson(
      (json['data'] as Map).cast<String, dynamic>(),
    );
  }

  /// PDF da árvore inteira ou, com [subcoligacao], de uma federação/partido.
  Future<List<int>> baixarPdf({
    required int ano,
    required String estado,
    required String cargo,
    String municipio = '',
    String subcoligacao = '',
  }) async {
    final res = await _client.get<List<int>>(
      '/api/mobile/eleitoral/coligacoes/export-pdf',
      queryParameters: _params(
        ano: ano,
        estado: estado,
        cargo: cargo,
        municipio: municipio,
        subcoligacao: subcoligacao,
      ),
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    final bytes = res.data;
    if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
      var motivo = 'Falha ao gerar o PDF (HTTP ${res.statusCode})';
      if (bytes != null && bytes.isNotEmpty) {
        try {
          final json = jsonDecode(utf8.decode(bytes));
          if (json is Map && json['error'] is String) {
            motivo = json['error'] as String;
          }
        } catch (_) {}
      }
      throw Exception(motivo);
    }
    return bytes;
  }
}
