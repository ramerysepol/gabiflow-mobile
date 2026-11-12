// Kanban e Painel (Etapa 3): lista por status, KPIs, mudança de status e
// prévia do aviso ao munícipe. Mesmo envelope {success, data} do restante.

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/storage_service.dart';
import '../models/demanda_extras.dart';
import '../models/demanda_kpis_model.dart';
import '../models/demanda_model.dart';

class DemandaPainelDataSource {
  DemandaPainelDataSource(this._api);

  final ApiClient _api;
  static const _base = '/api/mobile/demandas';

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

  Map<String, dynamic> _obj(Map<String, dynamic>? body) {
    if (body == null) throw Exception('Resposta vazia do servidor');
    if (body['success'] == false) {
      throw Exception(body['error']?.toString() ?? 'Erro desconhecido');
    }
    final d = body['data'];
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return Map<String, dynamic>.from(d);
  }

  /// As [porStatus] primeiras demandas de CADA status + contadores.
  Future<DemandaListaResposta> listarPorStatus({
    int porStatus = 30,
    DemandaFiltros filtros = const DemandaFiltros(),
  }) async {
    final r = await _api.get<Map<String, dynamic>>(
      _base,
      queryParameters: {
        ...filtros.toQuery(),
        'porStatus': porStatus,
        'ordem': 'prazo',
      },
      options: await _auth(),
    );
    return DemandaListaResposta.fromJson(_obj(r.data));
  }

  Future<DemandaKpis> kpis({String periodo = '30d', String? area}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/kpis',
      queryParameters: {'periodo': periodo, if (area != null) 'area': area},
      options: await _auth(),
    );
    return DemandaKpis.fromJson(_obj(r.data));
  }

  Future<void> mudarStatus(
    int id,
    String status, {
    bool avisar = false,
    String? mensagem,
  }) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$_base/$id/status',
      data: {
        'status': status,
        'notificarMunicipe': avisar,
        if (avisar && mensagem != null && mensagem.trim().isNotEmpty)
          'mensagem': mensagem.trim(),
      },
      options: await _auth(),
    );
    _obj(r.data);
  }

  /// Texto do aviso; vazio quando o status não tem template configurado.
  Future<String> previaRetorno(int id, String status) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/$id/retorno/previa',
      queryParameters: {'status': status},
      options: await _auth(),
    );
    return _obj(r.data)['mensagem']?.toString() ?? '';
  }
}
