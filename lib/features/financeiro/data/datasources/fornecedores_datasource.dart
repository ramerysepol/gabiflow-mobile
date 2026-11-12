import '../../../../core/network/api_client.dart';
import '../models/fornecedor_models.dart';
import 'financeiro_http.dart';

/// Resultado do DELETE: sem lancamentos e' excluido; com lancamentos, so desativado.
class ResultadoExclusao {
  const ResultadoExclusao({required this.excluido, required this.desativado});
  final bool excluido;
  final bool desativado;
}

/// CRUD de fornecedores (tela de gestao).
class FornecedoresDataSource {
  FornecedoresDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// GET fornecedores?q=&ativo=1&limit=. [soAtivos] falso = traz inativos tambem.
  Future<List<Fornecedor>> listar({
    String q = '',
    bool soAtivos = true,
  }) async => [
    for (final f in await _h.lista(
      _h.get(
        '/fornecedores',
        query: {
          if (q.trim().isNotEmpty) 'q': q.trim(),
          if (soAtivos) 'ativo': 1,
          'limit': 500,
        },
      ),
    ))
      Fornecedor.fromJson(f),
  ];

  /// POST fornecedores
  Future<Fornecedor> criar(Map<String, dynamic> payload) async =>
      Fornecedor.fromJson(
        await _h.obj(_h.post('/fornecedores', corpo: payload)),
      );

  /// PATCH fornecedores/:id
  Future<Fornecedor> atualizar(int id, Map<String, dynamic> payload) async =>
      Fornecedor.fromJson(
        await _h.obj(_h.patch('/fornecedores/$id', corpo: payload)),
      );

  /// DELETE fornecedores/:id (exige finances:delete)
  Future<ResultadoExclusao> excluir(int id) async {
    final d = await _h.obj(_h.delete('/fornecedores/$id'));
    return ResultadoExclusao(
      excluido: d['excluido'] == true,
      desativado: d['desativado'] == true,
    );
  }
}
