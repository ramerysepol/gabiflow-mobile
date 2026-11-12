// /api/mobile/users — listar, criar e papéis. Envelope {success, data}.

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/usuario_logica.dart';
import '../models/demanda_model.dart';
import 'erro_api.dart';

class UsuariosDataSource {
  UsuariosDataSource(this._api);

  final ApiClient _api;
  static const _base = '/api/mobile/users';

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
      throw ErroApi(
        body['error']?.toString() ?? 'Erro desconhecido',
        codigo: body['code']?.toString(),
      );
    }
    return body['data'];
  }

  DemandaPessoa _pessoa(Map<dynamic, dynamic> m) => DemandaPessoa(
    id: int.tryParse('${m['id']}') ?? 0,
    nome: '${m['name'] ?? '—'}',
    email: m['email']?.toString(),
  );

  Future<List<DemandaPessoa>> listar({String? busca}) async {
    try {
      final r = await _api.get<Map<String, dynamic>>(
        _base,
        queryParameters: {
          if (busca != null && busca.isNotEmpty) 'search': busca,
        },
        options: await _auth(),
      );
      final d = _data(r.data);
      final itens = d is Map ? d['items'] : null;
      if (itens is! List) return const [];
      return [
        for (final e in itens)
          if (e is Map) _pessoa(e),
      ];
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  /// Cria o usuário e devolve-o como [DemandaPessoa]. Lança [ErroApi]
  /// (409 EMAIL_IN_USE, 400 MISSING_FIELDS/INVALID_ROLE).
  Future<DemandaPessoa> criar(Map<String, dynamic> corpo) async {
    try {
      final r = await _api.post<Map<String, dynamic>>(
        _base,
        data: corpo,
        options: await _auth(),
      );
      final d = _data(r.data);
      if (d is! Map) throw Exception('Resposta inesperada do servidor');
      return _pessoa(d);
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Future<List<PapelUsuario>> papeis() async {
    try {
      final r = await _api.get<Map<String, dynamic>>(
        '$_base/roles',
        options: await _auth(),
      );
      final d = _data(r.data);
      if (d is! List) return const [];
      return [
        for (final e in d)
          if (e is Map) PapelUsuario.fromJson(Map<String, dynamic>.from(e)),
      ];
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }
}
