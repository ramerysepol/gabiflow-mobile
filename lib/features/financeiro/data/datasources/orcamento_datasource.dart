import '../../../../core/network/api_client.dart';
import '../models/orcamento_models.dart';
import 'financeiro_http.dart';

/// Orcamento anual (planejado x realizado por rubrica).
class OrcamentoDataSource {
  OrcamentoDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// GET orcamento?ano=
  Future<Orcamento> obter(int ano) async => Orcamento.fromJson(
    await _h.obj(_h.get('/orcamento', query: {'ano': ano})),
  );

  /// PUT orcamento { ano, linhas:[{rubricaId, planejado}] }
  Future<Orcamento> salvar(int ano, Map<int, double> planejado) async =>
      Orcamento.fromJson(
        await _h.obj(
          _h.put(
            '/orcamento',
            corpo: {
              'ano': ano,
              'linhas': [
                for (final e in planejado.entries)
                  {'rubricaId': e.key, 'planejado': e.value},
              ],
            },
          ),
        ),
      );
}
