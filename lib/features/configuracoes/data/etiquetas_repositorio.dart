import '../../../core/network/api_client.dart';
import '../domain/etiqueta_modelo.dart';
import 'config_http.dart';

/// Rotas WEB (Bearer): /api/label-templates (GET/POST) e
/// /api/label-templates/:id (PUT regrava os campos ou, com corpo só
/// `{active}`, apenas liga/desliga o modelo; DELETE também desativa).
class EtiquetasRepositorio {
  EtiquetasRepositorio(this._api);
  final ApiClient _api;

  Future<List<ModeloEtiqueta>> listar() async {
    final r = await executar(() => _api.get<dynamic>('/api/label-templates'));
    final data = corpoOk(r, 'Erro ao carregar os modelos de etiquetas')['data'];
    if (data is! List) return const [];
    return [
      for (final d in data)
        if (d is Map) ModeloEtiqueta.fromJson(Map<String, dynamic>.from(d)),
    ];
  }

  Future<void> criar(ModeloEtiqueta m) async {
    final r = await executar(
      () => _api.post<dynamic>('/api/label-templates', data: m.toJson()),
    );
    corpoOk(r, 'Erro ao salvar o modelo');
  }

  Future<void> atualizar(int id, ModeloEtiqueta m) async {
    final r = await executar(
      () => _api.put<dynamic>('/api/label-templates/$id', data: m.toJson()),
    );
    corpoOk(r, 'Erro ao salvar o modelo');
  }

  Future<void> desativar(int id) => definirAtivo(id, false);

  Future<void> reativar(int id) => definirAtivo(id, true);

  /// PUT parcial: só `{active}`, sem tocar nas medidas.
  Future<void> definirAtivo(int id, bool ativo) async {
    final r = await executar(
      () => _api.put<dynamic>(
        '/api/label-templates/$id',
        data: {'active': ativo},
      ),
    );
    corpoOk(
      r,
      ativo ? 'Erro ao reativar o modelo' : 'Erro ao desativar o modelo',
    );
  }
}
