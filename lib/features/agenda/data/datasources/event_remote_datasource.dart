// Contrato: GET /api/mobile/events?start_date=&end_date=
// retorna {success, data: {items: [...]}}
// POST /api/mobile/events — {titulo, descricao, start_date, end_date, location, type, participant_ids}

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/vinculos_evento.dart';
import '../models/event_model.dart';

abstract class EventRemoteDataSource {
  Future<EventListResponse> getEvents({
    String? startDate,
    String? endDate,
    int? eleitorId,
    int? demandaId,
  });
  Future<EventModel> getEventById(String id);
  Future<EventModel> createEvent(Map<String, dynamic> body);
  Future<EventModel> updateEvent(String id, Map<String, dynamic> body);
  Future<void> deleteEvent(String id);
}

class EventRemoteDataSourceImpl implements EventRemoteDataSource {
  final ApiClient _apiClient;

  EventRemoteDataSourceImpl(this._apiClient);

  Future<Options> _authOptions() async {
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

  /// O ApiClient nao lanca em 4xx; sem isto um 400 (ex.: regra de repeticao
  /// invalida) seria tratado como sucesso.
  Map<String, dynamic> _dadosOuErro(Response<Map<String, dynamic>> r) {
    final body = r.data;
    if (body == null || body['success'] != true) {
      final codigo = body?['code'] ?? body?['error_code'];
      final msg = body?['error']?.toString() ?? 'Falha (${r.statusCode})';
      throw Exception(codigo != null ? '$codigo: $msg' : msg);
    }
    return body['data'] as Map<String, dynamic>? ?? {};
  }

  @override
  Future<EventListResponse> getEvents({
    String? startDate,
    String? endDate,
    int? eleitorId,
    int? demandaId,
  }) async {
    final opts = await _authOptions();
    final params = <String, dynamic>{};
    if (startDate != null) params['start_date'] = startDate;
    if (endDate != null) params['end_date'] = endDate;
    params.addAll(
      consultaVinculosEvento(eleitorId: eleitorId, demandaId: demandaId),
    );

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/mobile/events',
      queryParameters: params.isNotEmpty ? params : null,
      options: opts,
    );
    // O ApiClient aceita status < 500 sem lançar; um 401/403/4xx viraria
    // silenciosamente uma lista vazia ("Sem compromissos"). Trate como erro.
    final body = response.data;
    if (response.statusCode != 200 || body == null || body['success'] != true) {
      final codigo = body?['code'] ?? body?['error_code'];
      final msg =
          (body?['error'] as String?) ??
          'Falha ao carregar a agenda (${response.statusCode})';
      throw Exception(codigo != null ? '$codigo: $msg' : msg);
    }
    final data = body['data'] as Map<String, dynamic>? ?? {};
    return EventListResponse.fromJson(data);
  }

  @override
  Future<EventModel> getEventById(String id) async {
    final opts = await _authOptions();
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/mobile/events/$id',
      options: opts,
    );
    // 403/404 chegam como resposta normal: sem isto abriria um evento vazio.
    return EventModel.fromJson(_dadosOuErro(response));
  }

  @override
  Future<EventModel> createEvent(Map<String, dynamic> body) async {
    final opts = await _authOptions();
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/mobile/events',
      data: body,
      options: opts,
    );
    return EventModel.fromJson(_dadosOuErro(response));
  }

  @override
  Future<EventModel> updateEvent(String id, Map<String, dynamic> body) async {
    final opts = await _authOptions();
    final response = await _apiClient.put<Map<String, dynamic>>(
      '/api/mobile/events/$id',
      data: body,
      options: opts,
    );
    return EventModel.fromJson(_dadosOuErro(response));
  }

  @override
  Future<void> deleteEvent(String id) async {
    final opts = await _authOptions();
    final response = await _apiClient.delete<Map<String, dynamic>>(
      '/api/mobile/events/$id',
      options: opts,
    );
    // 403/404 não lançam: confere o envelope para não mostrar falso sucesso.
    _dadosOuErro(response);
  }
}
