// Colaboradores: rotas web /api/people (Bearer ok). A lista e o detalhe
// devolvem objeto/array CRUOS (sem {success,data}); erros vem como {error}.
import '../../../core/network/api_client.dart';
import '../domain/colaborador_modelo.dart';
import 'equipe_http.dart';

class ColaboradoresDataSource {
  ColaboradoresDataSource(this._api);
  final ApiClient _api;

  Future<List<Colaborador>> listar(Map<String, String> query) async {
    final r = await _api.get<dynamic>('/api/people', queryParameters: query);
    final d = desembrulhar(corpoOuErro(r));
    if (d is! List) return const [];
    return [
      for (final e in d)
        if (e is Map) Colaborador.fromJson(e),
    ];
  }

  Future<OpcoesColaboradores> opcoes() async {
    final r = await _api.get<dynamic>('/api/people/filter-options');
    final d = corpoOuErro(r);
    return d is Map
        ? OpcoesColaboradores.fromJson(d)
        : const OpcoesColaboradores();
  }

  Future<Colaborador> criar(Map<String, dynamic> corpo) async {
    final r = await _api.post<dynamic>('/api/people', data: corpo);
    final d = corpoOuErro(r);
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return Colaborador.fromJson(d);
  }

  Future<Colaborador> editar(int id, Map<String, dynamic> corpo) async {
    final r = await _api.put<dynamic>('/api/people/$id', data: corpo);
    final d = corpoOuErro(r);
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return Colaborador.fromJson(d);
  }

  Future<void> excluir(int id) async {
    final r = await _api.delete<dynamic>('/api/people/$id');
    corpoOuErro(r);
  }
}
