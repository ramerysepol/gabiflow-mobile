import '../../../../core/network/api_client.dart';
import '../models/config_models.dart';
import 'financeiro_http.dart';

/// Configuracao do modulo e importacao CEAP.
class CeapDataSource {
  CeapDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// GET config
  Future<FinanceiroConfig> config() async =>
      FinanceiroConfig.fromJson(await _h.obj(_h.get('/config')));

  /// PUT config (exige finances:config)
  Future<FinanceiroConfig> salvarConfig(Map<String, dynamic> payload) async =>
      FinanceiroConfig.fromJson(
        await _h.obj(_h.put('/config', corpo: payload)),
      );

  /// GET ceap/importar (historico, mais recente primeiro)
  Future<List<ImportacaoCeap>> historico() async => [
    for (final i in await _h.lista(_h.get('/ceap/importar')))
      ImportacaoCeap.fromJson(i),
  ];

  /// POST ceap/importar { ano, mes } (ate 300 s; exige finances:config)
  Future<ResultadoImportacaoCeap> importar({
    required int ano,
    required int mes,
  }) async => ResultadoImportacaoCeap.fromJson(
    await _h.obj(
      _h.post(
        '/ceap/importar',
        corpo: {'ano': ano, 'mes': mes},
        espera: const Duration(seconds: 310),
      ),
    ),
  );

  /// GET ceap/deputado/buscar?nome=&uf= -> { candidatos }
  Future<List<DeputadoCamara>> buscarDeputado(String nome, {String? uf}) async {
    final d = await _h.obj(
      _h.get(
        '/ceap/deputado/buscar',
        query: {
          'nome': nome.trim(),
          if (uf != null && uf.trim().isNotEmpty) 'uf': uf.trim().toUpperCase(),
        },
      ),
    );
    final lista = d['candidatos'];
    return [
      if (lista is List)
        for (final c in lista)
          if (c is Map) DeputadoCamara.fromJson(Map<String, dynamic>.from(c)),
    ];
  }
}
