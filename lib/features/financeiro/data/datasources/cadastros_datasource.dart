import '../../../../core/network/api_client.dart';
import '../models/cadastro_models.dart';
import 'financeiro_http.dart';

/// Verbas, rubricas e contas (configuracoes; exige finances:config para escrever).
class CadastrosDataSource {
  CadastrosDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// GET verbas (todas, com rubricas e tetos)
  Future<List<VerbaCadastro>> verbas() async => [
    for (final v in await _h.lista(_h.get('/verbas')))
      VerbaCadastro.fromJson(v),
  ];

  Future<VerbaCadastro> criarVerba(Map<String, dynamic> p) async =>
      VerbaCadastro.fromJson(await _h.obj(_h.post('/verbas', corpo: p)));

  Future<VerbaCadastro> atualizarVerba(int id, Map<String, dynamic> p) async =>
      VerbaCadastro.fromJson(await _h.obj(_h.patch('/verbas/$id', corpo: p)));

  /// DELETE verbas/:id — com lancamentos a verba so e' desativada.
  Future<bool> excluirVerba(int id) async {
    final d = await _h.obj(_h.delete('/verbas/$id'));
    return d['desativada'] == true;
  }

  /// POST verbas/:id/rubricas (devolve a verba atualizada)
  Future<VerbaCadastro> criarRubrica(
    int verbaId,
    Map<String, dynamic> p,
  ) async => VerbaCadastro.fromJson(
    await _h.obj(_h.post('/verbas/$verbaId/rubricas', corpo: p)),
  );

  Future<VerbaCadastro> atualizarRubrica(
    int verbaId,
    int rubricaId,
    Map<String, dynamic> p,
  ) async => VerbaCadastro.fromJson(
    await _h.obj(_h.patch('/verbas/$verbaId/rubricas/$rubricaId', corpo: p)),
  );

  Future<VerbaCadastro> excluirRubrica(int verbaId, int rubricaId) async =>
      VerbaCadastro.fromJson(
        await _h.obj(_h.delete('/verbas/$verbaId/rubricas/$rubricaId')),
      );

  /// GET contas (todas)
  Future<List<ContaFinanceira>> contas() async => [
    for (final c in await _h.lista(_h.get('/contas')))
      ContaFinanceira.fromJson(c),
  ];

  Future<ContaFinanceira> criarConta(Map<String, dynamic> p) async =>
      ContaFinanceira.fromJson(await _h.obj(_h.post('/contas', corpo: p)));

  Future<ContaFinanceira> atualizarConta(
    int id,
    Map<String, dynamic> p,
  ) async =>
      ContaFinanceira.fromJson(await _h.obj(_h.patch('/contas/$id', corpo: p)));
}
