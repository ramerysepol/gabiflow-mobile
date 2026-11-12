import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/ia_chat_models.dart';
import '../models/ia_models.dart';

/// Parâmetros dos cards do hub. O servidor assume 'BA' quando falta `uf`,
/// então candidatos de outro estado precisam enviá-la sempre.
Map<String, dynamic> parametrosCardIa(String sequencial, int ano, String uf) =>
    {'sequencial': sequencial, 'ano': ano, 'uf': uf};

/// Datasource do Command Center IA.
/// Endpoints exclusivos mobile: /api/mobile/eleitoral/ia/*
class IaRemoteDatasource {
  const IaRemoteDatasource(this._client);

  final ApiClient _client;

  Future<IaInsightModel> getInsightDia({
    required String sequencial,
    required int ano,
    required String uf,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/ia/insight-dia',
      queryParameters: parametrosCardIa(sequencial, ano, uf),
    );
    return IaInsightModel.fromJson(
      _extractData(res.data) as Map<String, dynamic>,
    );
  }

  Future<List<IaAlertaModel>> getAlertas({
    required String sequencial,
    required int ano,
    required String uf,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/ia/alertas',
      queryParameters: parametrosCardIa(sequencial, ano, uf),
    );
    final data = _extractData(res.data) as Map<String, dynamic>;
    return (data['alertas'] as List? ?? [])
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => IaAlertaModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<IaBriefingModel> getBriefing({
    required String sequencial,
    required int ano,
    required String uf,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/ia/briefing',
      queryParameters: parametrosCardIa(sequencial, ano, uf),
    );
    return IaBriefingModel.fromJson(
      _extractData(res.data) as Map<String, dynamic>,
    );
  }

  Future<IaRadarModel> getRadarTerritorial({
    required String sequencial,
    required int ano,
    required String uf,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/ia/radar-territorial',
      queryParameters: parametrosCardIa(sequencial, ano, uf),
    );
    return IaRadarModel.fromJson(
      _extractData(res.data) as Map<String, dynamic>,
    );
  }

  /// Abre o chat SSE e emite os eventos conforme chegam.
  /// O stream fecha quando o servidor envia `done`/`error` ou a conexão cai.
  Stream<IaChatEvent> chatStream({
    required String pergunta,
    required Map<String, dynamic> contexto,
    List<Map<String, String>> historico = const [],
    CancelToken? cancelToken,
  }) async* {
    final res = await _client.postStream(
      '/api/mobile/eleitoral/ia/chat',
      data: {
        'pergunta': pergunta,
        'contexto': contexto,
        'historico': historico,
      },
      cancelToken: cancelToken,
    );

    final body = res.data;
    if (body == null) {
      throw Exception('Resposta vazia do servidor');
    }

    // Status != 200 → corpo é um JSON de erro, não um stream SSE
    if (res.statusCode != 200) {
      final bytes = await body.stream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      String message = 'Erro ${res.statusCode}';
      try {
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is Map && decoded['error'] != null) {
          message = decoded['error'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }

    // Parser SSE: linhas "data: {json}" separadas por linha em branco.
    // Linhas começando com ":" são keepalive e devem ser ignoradas.
    final lines = body.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    var dataBuffer = StringBuffer();
    await for (final line in lines) {
      if (line.isEmpty) {
        if (dataBuffer.isNotEmpty) {
          final payload = dataBuffer.toString();
          dataBuffer = StringBuffer();
          try {
            final json = jsonDecode(payload) as Map<String, dynamic>;
            final event = IaChatEvent.fromJson(json);
            yield event;
            if (event.type == 'done') return;
          } catch (_) {
            // payload malformado — ignora e segue o stream
          }
        }
        continue;
      }
      if (line.startsWith(':')) continue; // keepalive
      if (line.startsWith('data:')) {
        dataBuffer.write(line.substring(5).trimLeft());
      }
    }
  }

  /// Exporta uma conversa do Command Center em PDF (bytes), como na tela.
  /// Endpoint exclusivo mobile: POST /api/mobile/eleitoral/ia/exportar-pdf.
  Future<List<int>> exportarConversaPdf({
    required Map<String, dynamic> contexto,
    required List<Map<String, dynamic>> mensagens,
  }) async {
    final res = await _client.post<List<int>>(
      '/api/mobile/eleitoral/ia/exportar-pdf',
      data: {'contexto': contexto, 'mensagens': mensagens},
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    return _bytesOuErro(res);
  }

  List<int> _bytesOuErro(Response<List<int>> res) {
    final bytes = res.data;
    // 401/403/404 chegam como JSON em bytes (validateStatus < 500)
    if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
      String motivo = 'Falha ao gerar o PDF (HTTP ${res.statusCode})';
      if (bytes != null && bytes.isNotEmpty) {
        try {
          final json = jsonDecode(utf8.decode(bytes));
          if (json is Map && json['error'] is String) {
            motivo = json['error'] as String;
          }
        } catch (_) {
          // corpo não é JSON: mantém a mensagem genérica
        }
      }
      throw Exception(motivo);
    }
    return bytes;
  }

  /// Baixa o relatório por bairro em PDF (bytes).
  /// Endpoint exclusivo mobile: /api/mobile/eleitoral/bairros/relatorio-pdf.
  /// [tipo]: votos | fracos | evolucao | gabinete.
  Future<List<int>> baixarRelatorioBairrosPdf({
    required String tipo,
    required String sequencial,
    required String ano,
    required String uf,
    String? municipio,
    String? cargoAlvo,
    String? anoAlvo,
    String? bairro,
    String? cargo,
  }) async {
    final res = await _client.get<List<int>>(
      '/api/mobile/eleitoral/bairros/relatorio-pdf',
      queryParameters: {
        'tipo': tipo,
        'sequencial': sequencial,
        'ano': ano,
        'uf': uf,
        if (municipio != null && municipio.trim().isNotEmpty)
          'municipio': municipio.trim(),
        if (cargoAlvo != null && cargoAlvo.isNotEmpty) 'cargo_alvo': cargoAlvo,
        if (anoAlvo != null && anoAlvo.isNotEmpty) 'ano_alvo': anoAlvo,
        if (bairro != null && bairro.trim().isNotEmpty) 'bairro': bairro.trim(),
        if (cargo != null && cargo.isNotEmpty) 'cargo': cargo,
      },
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
        // O servidor renderiza o PDF com Chromium: pode levar alguns segundos.
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    final bytes = res.data;
    // 401/403/404 chegam como JSON em bytes (validateStatus < 500)
    if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
      String motivo = 'Falha ao gerar o PDF (HTTP ${res.statusCode})';
      if (bytes != null && bytes.isNotEmpty) {
        try {
          final json = jsonDecode(utf8.decode(bytes));
          if (json is Map && json['error'] is String) {
            motivo = json['error'] as String;
          }
        } catch (_) {
          // corpo não é JSON: mantém a mensagem genérica
        }
      }
      throw Exception(motivo);
    }
    return bytes;
  }

  dynamic _extractData(Map<String, dynamic>? json) {
    if (json == null) throw Exception('Resposta vazia do servidor');
    if (json['success'] != true || json['data'] == null) {
      // 4xx chega como resposta normal (validateStatus < 500).
      throw Exception(json['error'] ?? 'Erro desconhecido');
    }
    return json['data'];
  }
}
