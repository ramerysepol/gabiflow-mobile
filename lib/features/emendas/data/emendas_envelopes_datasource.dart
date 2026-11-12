// Envelopes (emendas) na API mobile: /api/mobile/emendas e /:id.

import '../../../core/network/api_client.dart';
import '../domain/filtros_emenda.dart';
import 'models/envelope_modelos.dart';
import 'resposta_api.dart';

class EmendasEnvelopesDataSource {
  EmendasEnvelopesDataSource(this._api);

  final ApiClient _api;
  static const base = '/api/mobile/emendas';

  Future<ListaEmendasResultado> listar(FiltrosEmenda f) async {
    final r = await _api.get<Map<String, dynamic>>(
      base,
      queryParameters: f.toQuery(),
    );
    return ListaEmendasResultado.fromJson(objetoDaResposta(r));
  }

  Future<EmendaDetalhe> obter(int id) async {
    final r = await _api.get<Map<String, dynamic>>('$base/$id');
    return EmendaDetalhe.fromJson(objetoDaResposta(r));
  }

  /// POST /emendas (201).
  Future<EmendaDetalhe> criar(Map<String, dynamic> corpo) async {
    final r = await _api.post<Map<String, dynamic>>(base, data: corpo);
    return EmendaDetalhe.fromJson(objetoDaResposta(r));
  }

  Future<EmendaDetalhe> atualizar(int id, Map<String, dynamic> corpo) async {
    final r = await _api.patch<Map<String, dynamic>>('$base/$id', data: corpo);
    return EmendaDetalhe.fromJson(objetoDaResposta(r));
  }

  Future<void> excluir(int id) async {
    dadosDaResposta(await _api.delete<Map<String, dynamic>>('$base/$id'));
  }
}
