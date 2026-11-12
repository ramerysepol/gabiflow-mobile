// Integracoes: /api/external/whatsapp/keys (somente admin no servidor),
// /api/whatsapp/phone-management/numbers e /api/whatsapp/zapi/status.
import '../domain/integracoes_logica.dart';
import 'gestao_http.dart';

class IntegracoesDataSource {
  IntegracoesDataSource(this._h);
  final GestaoHttp _h;

  static const _chaves = '/api/external/whatsapp/keys';

  Future<List<ChaveApi>> chaves() async {
    final d = (await _h.get(_chaves))['data'];
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) ChaveApi.fromJson(e.cast<String, dynamic>()),
    ];
  }

  Future<ChaveCriada> criarChave(Map<String, dynamic> corpo) async {
    final env = await _h.post(_chaves, corpo);
    return ChaveCriada.fromData(dadosDe(env), '${corpo['name']}');
  }

  Future<void> revogarChave(String id) async {
    await _h.delete(_chaves, query: {'id': id});
  }

  /// Gabinete so' com Z-API nao tem credencial Meta: a rota responde 404
  /// "Nenhuma credencial Meta ativa", que aqui e' simplesmente lista vazia.
  Future<List<NumeroMeta>> numerosMeta() async {
    final Object? d;
    try {
      d = (await _h.get('/api/whatsapp/phone-management/numbers'))['data'];
    } on GestaoErro catch (e) {
      if (e.status == 404) return const [];
      rethrow;
    }
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) NumeroMeta.fromJson(e.cast<String, dynamic>()),
    ];
  }

  Future<StatusZapi> statusZapi() async =>
      StatusZapi.fromData(dadosDe(await _h.get('/api/whatsapp/zapi/status')));
}
