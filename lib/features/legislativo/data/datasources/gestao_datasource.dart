// Fase B: cadastro de proposicoes, importacao pelo link, monitorados, emendas
// de terceiros, Casa e configuracao (todas em /api/mobile/legislativo/...).

import '../../../../core/network/api_client.dart';
import '../models/casa_config_model.dart';
import '../models/detalhe_model.dart';
import '../models/importacao_model.dart';
import '../models/json_util.dart';
import '../models/monitorado_model.dart';
import '../models/proposicao_model.dart';
import 'legislativo_http.dart';

class GestaoDataSource {
  GestaoDataSource(ApiClient client) : _http = LegislativoHttp(client);

  final LegislativoHttp _http;
  static const _b = baseLegislativo;

  // ---- Proposicoes: cadastro manual e importacao pelo link ------------------
  /// POST /proposicoes (201) -> proposicao criada.
  Future<Proposicao> criarProposicao(Map<String, dynamic> corpo) async =>
      Proposicao.fromJson(
        mapa(await _http.post('$_b/proposicoes', corpo: corpo)),
      );

  /// POST /proposicoes/importar-link: a IA le a pagina (ate 120 s).
  Future<PreviaImportacao> previaImportacao(String url) async =>
      PreviaImportacao.fromJson(
        mapa(
          await _http.post(
            '$_b/proposicoes/importar-link',
            corpo: {'url': url},
            timeout: timeoutOperacaoLonga,
          ),
        ),
      );

  /// POST /proposicoes/importar-link/confirmar (201).
  Future<ProposicaoDetalhe> confirmarImportacao(
    Map<String, dynamic> corpo,
  ) async => ProposicaoDetalhe.fromJson(
    mapa(
      await _http.post('$_b/proposicoes/importar-link/confirmar', corpo: corpo),
    ),
  );

  // ---- Monitorados -----------------------------------------------------------
  Future<List<Monitorado>> monitorados() async {
    final d = await _http.get('$_b/monitorados');
    final lista = d is List ? d : mapa(d)['items'];
    return listaMapas(lista).map(Monitorado.fromJson).toList();
  }

  Future<Monitorado> criarMonitorado(Map<String, dynamic> corpo) async =>
      Monitorado.fromJson(
        mapa(await _http.post('$_b/monitorados', corpo: corpo)),
      );

  Future<Monitorado> atualizarMonitorado(
    int id,
    Map<String, dynamic> corpo,
  ) async => Monitorado.fromJson(
    mapa(await _http.put('$_b/monitorados/$id', corpo: corpo)),
  );

  Future<void> removerMonitorado(int id) async {
    await _http.delete('$_b/monitorados/$id');
  }

  Future<List<ParlamentarExterno>> buscarParlamentarMonitorado(
    String nome,
  ) async => _candidatos(
    await _http.post(
      '$_b/monitorados/buscar-parlamentar',
      corpo: {'nome': nome},
    ),
  );

  Future<ProposicoesDoMonitorado> proposicoesDoMonitorado(
    int id, {
    int pagina = 1,
    int limite = 20,
  }) async => ProposicoesDoMonitorado.fromJson(
    mapa(
      await _http.get(
        '$_b/monitorados/$id/proposicoes',
        query: {'pagina': pagina, 'limite': limite},
      ),
    ),
  );

  Future<PaginaEmendasTerceiros> emendasTerceiros(
    Map<String, dynamic> query,
  ) async => PaginaEmendasTerceiros.fromJson(
    mapa(await _http.get('$_b/emendas-terceiros', query: query)),
  );

  // ---- Casa e configuracao -----------------------------------------------------
  Future<Casa> casa() async => Casa.fromJson(mapa(await _http.get('$_b/casa')));

  Future<Casa> salvarCasa(Map<String, dynamic> corpo) async =>
      Casa.fromJson(mapa(await _http.put('$_b/casa', corpo: corpo)));

  /// POST /casa/sugerir-fonte (consulta a rede, ate 30 s).
  Future<SugestaoFonte> sugerirFonte(
    String esfera, {
    String? uf,
    String? municipio,
  }) async => SugestaoFonte.fromJson(
    mapa(
      await _http.post(
        '$_b/casa/sugerir-fonte',
        corpo: {'esfera': esfera, 'uf': uf, 'municipio': municipio},
        timeout: const Duration(seconds: 40),
      ),
    ),
  );

  Future<List<ParlamentarExterno>> buscarParlamentarCasa(String nome) async =>
      _candidatos(
        await _http.post('$_b/casa/buscar-parlamentar', corpo: {'nome': nome}),
      );

  Future<ResultadoTesteFonte> testarFonte() async =>
      ResultadoTesteFonte.fromJson(
        mapa(
          await _http.post('$_b/casa/testar', timeout: timeoutOperacaoLonga),
        ),
      );

  Future<ConfigLegislativo> config() async =>
      ConfigLegislativo.fromJson(mapa(await _http.get('$_b/config')));

  Future<ConfigLegislativo> salvarConfig(Map<String, dynamic> corpo) async =>
      ConfigLegislativo.fromJson(
        mapa(await _http.put('$_b/config', corpo: corpo)),
      );

  List<ParlamentarExterno> _candidatos(Object? d) => listaMapas(
    d is List ? d : mapa(d)['items'],
  ).map(ParlamentarExterno.fromJson).toList();
}
