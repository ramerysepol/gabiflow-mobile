/// Chamadas das ações da ficha: representantes, documentos, emendas, visita.
library;

import '../../../../core/network/api_client.dart';
import '../models/constituent_model.dart';
import '../models/municipe_vinculos.dart';
import 'resposta_municipe.dart';

class MunicipeAcoesDataSource {
  MunicipeAcoesDataSource(this._api);

  final ApiClient _api;

  /// Rota web com Bearer: devolve array puro `[{id, name, organization, ...}]`.
  Future<List<RepresentanteResumo>> buscarRepresentantes(String termo) async {
    final r = await _api.get<dynamic>(
      '/api/people',
      queryParameters: {
        'representante': 'true',
        if (termo.trim().isNotEmpty) 'search': termo.trim(),
      },
      options: await opcoesAutenticadas(),
    );
    final d = desembrulhar(r);
    final lista = d is List ? d : (d is Map ? d['items'] : null);
    if (lista is! List) return const [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map(RepresentanteResumo.fromJson)
        .where((e) => e.id != 0)
        .toList();
  }

  Future<List<DocumentoMunicipe>> listarDocumentos(String municipeId) async {
    final r = await _api.get<dynamic>(
      '/api/mobile/documents',
      queryParameters: {'constituentId': municipeId},
      options: await opcoesAutenticadas(),
    );
    final d = desembrulhar(r);
    final lista = d is Map ? d['items'] : d;
    if (lista is! List) return const [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map(DocumentoMunicipe.fromJson)
        .toList();
  }

  Future<EmendasDoMunicipe> listarEmendas(String municipeId) async {
    final r = await _api.get<dynamic>(
      '/api/mobile/emendas/destinacoes',
      queryParameters: {'eleitorId': municipeId, 'limit': 50},
      options: await opcoesAutenticadas(),
    );
    final d = desembrulharMapa(r);
    final itens = (d['items'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(EmendaMunicipe.fromJson)
        .toList();
    final total = (d['total'] as num?)?.toInt() ?? itens.length;
    return EmendasDoMunicipe(itens: itens, total: total);
  }

  Future<void> criarEvento(Map<String, dynamic> corpo) async {
    final r = await _api.post<dynamic>(
      '/api/mobile/events',
      data: corpo,
      options: await opcoesAutenticadas(),
    );
    desembrulhar(r);
  }
}
