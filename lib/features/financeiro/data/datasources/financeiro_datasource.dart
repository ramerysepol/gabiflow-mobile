import '../../../../core/network/api_client.dart';
import '../models/cadastro_models.dart';
import '../models/saldo_models.dart';
import 'financeiro_http.dart';

/// Painel e cadastros de apoio: saldo, evolucao, verbas, contas, fornecedores.
class FinanceiroDataSource {
  FinanceiroDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// GET saldo?competencia=YYYY-MM
  Future<SaldoResposta> saldo(String competencia) async =>
      SaldoResposta.fromJson(
        await _h.obj(_h.get('/saldo', query: {'competencia': competencia})),
      );

  /// GET kpis (evolucao de 12 meses)
  Future<List<EvolucaoMes>> evolucao(String competencia) async {
    final d = await _h.obj(
      _h.get('/kpis', query: {'periodo': 'mes', 'competencia': competencia}),
    );
    return [
      for (final m
          in (d['evolucaoMensal'] is List
              ? d['evolucaoMensal'] as List
              : const <Object?>[]))
        if (m is Map) EvolucaoMes.fromJson(Map<String, dynamic>.from(m)),
    ];
  }

  /// GET verbas?ativas=1 (com rubricas)
  Future<List<VerbaCadastro>> verbas() async => [
    for (final v in await _h.lista(_h.get('/verbas', query: {'ativas': 1})))
      VerbaCadastro.fromJson(v),
  ];

  /// GET contas?ativas=1
  Future<List<ContaFinanceira>> contas() async => [
    for (final c in await _h.lista(_h.get('/contas', query: {'ativas': 1})))
      ContaFinanceira.fromJson(c),
  ];

  /// GET fornecedores?q=&ativo=1&limit=
  Future<List<FornecedorResumo>> fornecedores({
    String q = '',
    int limit = 8,
  }) async => [
    for (final f in await _h.lista(
      _h.get(
        '/fornecedores',
        query: {
          if (q.trim().isNotEmpty) 'q': q.trim(),
          'ativo': 1,
          'limit': limit,
        },
      ),
    ))
      FornecedorResumo.fromJson(f),
  ];

  /// POST fornecedores
  Future<FornecedorResumo> criarFornecedor({
    required String nome,
    required String tipo,
    String? documento,
  }) async => FornecedorResumo.fromJson(
    await _h.obj(
      _h.post(
        '/fornecedores',
        corpo: {'nome': nome, 'tipo': tipo, 'documento': documento},
      ),
    ),
  );

  /// GET fornecedores/cnpj/:cnpj (dados publicos e/ou cadastro existente)
  Future<ConsultaCnpj> consultarCnpj(String cnpj) async =>
      ConsultaCnpj.fromJson(await _h.obj(_h.get('/fornecedores/cnpj/$cnpj')));
}
