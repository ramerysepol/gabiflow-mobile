import '../../../core/network/api_client.dart';
import '../domain/ia_modelos.dart';
import 'config_http.dart';

/// Rotas WEB (Bearer): /api/ai/model-config e /api/ai/provedores.
/// GET devolve `{success,data}`; a chave só trafega no PUT de provedores,
/// pelo ApiClient (que não registra corpo nem Authorization no log) e nunca é
/// lida de volta.
class IaRepositorio {
  IaRepositorio(this._api);
  final ApiClient _api;

  Future<ConfigIa> carregar() async {
    final r = await executar(() => _api.get<dynamic>('/api/ai/model-config'));
    final data = corpoOk(r, 'Erro ao carregar a configuração')['data'];
    if (data is! Map) throw ConfigErro('Resposta inesperada do servidor.');
    return ConfigIa.fromJson(Map<String, dynamic>.from(data));
  }

  /// Grava o modelo de UM módulo; devolve as escolhas atualizadas.
  Future<Map<String, String>> escolherModelo(
    String modulo,
    String modelo,
  ) async {
    final r = await executar(
      () => _api.put<dynamic>(
        '/api/ai/model-config',
        data: {'modulo': modulo, 'model': modelo},
      ),
    );
    final data = corpoOk(r, 'Erro ao salvar')['data'];
    final cfg = data is Map ? data['config'] : null;
    if (cfg is! Map) return {modulo: modelo};
    return {for (final e in cfg.entries) '${e.key}': '${e.value}'};
  }

  ChavesIa _chaves(Map<String, dynamic> corpo) {
    final d = corpo['data'];
    if (d is! Map) throw ConfigErro('Resposta inesperada do servidor.');
    return ChavesIa.fromJson(Map<String, dynamic>.from(d));
  }

  /// Valida a chave no provedor e salva criptografada. Devolve a situação nova
  /// e a mensagem do servidor.
  Future<({ChavesIa chaves, String? mensagem})> salvarChave(
    String provider,
    String chave,
  ) async {
    final r = await executar(
      () => _api.put<dynamic>(
        '/api/ai/provedores',
        data: {'provider': provider, 'apiKey': chave.trim()},
      ),
    );
    final corpo = corpoOk(r, 'Chave não salva');
    return (chaves: _chaves(corpo), mensagem: corpo['message']?.toString());
  }

  Future<ChavesIa> removerChave(String provider) async {
    final r = await executar(
      () => _api.delete<dynamic>(
        '/api/ai/provedores',
        data: {'provider': provider},
      ),
    );
    return _chaves(corpoOk(r, 'Não foi possível remover a chave'));
  }
}
