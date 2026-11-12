// Emendas a partir da demanda. Leitura: /api/mobile/emendas/{opcoes,destinacoes}.
// Criação: a web cria a destinação DENTRO de uma emenda (POST /emendas/:id/
// destinacoes). Aqui se assume o espelho mobile desse caminho (ver
// [caminhoCriacao]); a rota mobile ainda precisa existir no backend.

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/storage_service.dart';
import '../models/emenda_destinacao_model.dart';

class EmendaDemandaDataSource {
  EmendaDemandaDataSource(this._api);

  final ApiClient _api;
  static const _base = '/api/mobile/emendas';

  /// POST /api/mobile/emendas/{emendaId}/destinacoes
  static String caminhoCriacao(int emendaId) => '$_base/$emendaId/destinacoes';

  Future<Options> _auth() async {
    final token = await StorageService.getAccessToken();
    final tenant = await StorageService.getTenantConfig();
    return Options(
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'X-Tenant-ID': tenant?['subdomain'] as String? ?? '',
      },
    );
  }

  dynamic _data(Map<String, dynamic>? body) {
    if (body == null) throw Exception('Resposta vazia do servidor');
    if (body['success'] == false) {
      throw Exception(body['error']?.toString() ?? 'Erro desconhecido');
    }
    return body['data'];
  }

  Future<EmendaOpcoes> opcoes() async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/opcoes',
      options: await _auth(),
    );
    final d = _data(r.data);
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return EmendaOpcoes.fromJson(Map<String, dynamic>.from(d));
  }

  /// Cria a destinação na emenda [emendaId]. Lança
  /// [SaldoInsuficienteException] no 409 SALDO_INSUFICIENTE.
  Future<EmendaDestinacao> criarDestinacao(
    int emendaId,
    Map<String, dynamic> body,
  ) async {
    try {
      final r = await _api.post<Map<String, dynamic>>(
        caminhoCriacao(emendaId),
        data: body,
        options: await _auth(),
      );
      // O ApiClient aceita 4xx como resposta normal (validateStatus < 500):
      // o 409 chega aqui, não no catch de DioException.
      final corpo = r.data;
      if (r.statusCode == 409 &&
          corpo != null &&
          corpo['code'] == 'SALDO_INSUFICIENTE') {
        throw SaldoInsuficienteException(
          corpo['error']?.toString() ?? 'Valor excede o saldo da emenda.',
        );
      }
      final d = _data(r.data);
      if (d is! Map) throw Exception('Resposta inesperada do servidor');
      return EmendaDestinacao.fromJson(Map<String, dynamic>.from(d));
    } on DioException catch (e) {
      final corpo = e.response?.data;
      if (e.response?.statusCode == 409 &&
          corpo is Map &&
          corpo['code'] == 'SALDO_INSUFICIENTE') {
        throw SaldoInsuficienteException(
          corpo['error']?.toString() ?? 'Valor excede o saldo da emenda.',
        );
      }
      if (corpo is Map && corpo['error'] != null) {
        throw Exception(corpo['error'].toString());
      }
      rethrow;
    }
  }

  Future<List<EmendaDestinacao>> destinacoesDaDemanda(int demandaId) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/destinacoes',
      queryParameters: {'demandaId': demandaId, 'limit': 50},
      options: await _auth(),
    );
    final d = _data(r.data);
    final itens = d is Map ? d['items'] : null;
    if (itens is! List) return const [];
    return [
      for (final e in itens)
        if (e is Map) EmendaDestinacao.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// Municípios de uma UF (API pública do IBGE; código de 7 dígitos).
  Future<List<MunicipioIbge>> municipiosDaUf(String uf) async {
    final r =
        await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        ).get<List<dynamic>>(
          'https://servicodados.ibge.gov.br/api/v1/localidades/estados/$uf/municipios',
        );
    return [
      for (final e in r.data ?? const [])
        if (e is Map)
          MunicipioIbge(ibge: '${e['id']}', nome: '${e['nome']}', uf: uf),
    ];
  }
}
