// Chamadas do Legislativo (todas em /api/mobile/legislativo/...).

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/network/api_client.dart';
import '../models/alerta_painel_model.dart';
import '../models/detalhe_model.dart';
import '../models/filtros.dart';
import '../models/json_util.dart';
import '../models/sessao_model.dart';
import 'legislativo_http.dart';

class LegislativoDataSource {
  LegislativoDataSource(this._client) : _http = LegislativoHttp(_client);

  final ApiClient _client;
  final LegislativoHttp _http;

  static const _b = baseLegislativo;

  // ---- Painel e sincronizacao -------------------------------------------
  Future<PainelLegislativo> painel() async =>
      PainelLegislativo.fromJson(mapa(await _http.get('$_b/painel')));

  /// POST /sincronizar (ate 300 s; 429 SYNC_RATE_LIMIT, 409 SYNC_EM_ANDAMENTO).
  Future<ResultadoSync> sincronizar() async => ResultadoSync.fromJson(
    mapa(await _http.post('$_b/sincronizar', timeout: timeoutSincronizacao)),
  );

  // ---- Proposicoes ---------------------------------------------------------
  Future<PaginaProposicoes> proposicoes(
    ProposicaoFiltros f, {
    int pagina = 1,
    int limite = 20,
  }) async => PaginaProposicoes.fromJson(
    mapa(
      await _http.get(
        '$_b/proposicoes',
        query: f.toQuery(pagina: pagina, limite: limite),
      ),
    ),
  );

  Future<List<MonitoradoResumo>> monitorados() async {
    final d = await _http.get('$_b/monitorados');
    final lista = d is List ? d : mapa(d)['items'];
    return listaMapas(lista).map(MonitoradoResumo.fromJson).toList();
  }

  Future<ProposicaoDetalhe> proposicao(int id) async =>
      ProposicaoDetalhe.fromJson(mapa(await _http.get('$_b/proposicoes/$id')));

  /// PATCH (notas, tema, palavras-chave, arquivar). Devolve o detalhe novo ou nulo.
  Future<ProposicaoDetalhe?> atualizarProposicao(
    int id,
    Map<String, dynamic> campos,
  ) async =>
      _detalheOuNulo(await _http.patch('$_b/proposicoes/$id', corpo: campos));

  Future<ProposicaoDetalhe?> criarTramitacao(
    int id,
    Map<String, dynamic> payload,
  ) async => _detalheOuNulo(
    await _http.post('$_b/proposicoes/$id/tramitacoes', corpo: payload),
  );

  /// POST /proposicoes/:id/sincronizar -> { sync, proposicao }.
  Future<({ResultadoSync sync, ProposicaoDetalhe? proposicao})>
  sincronizarProposicao(int id) async {
    final d = mapa(
      await _http.post(
        '$_b/proposicoes/$id/sincronizar',
        timeout: timeoutOperacaoLonga,
      ),
    );
    return (
      sync: ResultadoSync.fromJson(mapa(d['sync'])),
      proposicao: _detalheOuNulo(d['proposicao']),
    );
  }

  Future<ProposicaoDetalhe?> reimportarPeloLink(int id) async => _detalheOuNulo(
    await _http.post(
      '$_b/proposicoes/$id/reimportar-link',
      timeout: timeoutOperacaoLonga,
    ),
  );

  ProposicaoDetalhe? _detalheOuNulo(Object? d) => ProposicaoDetalhe.ehDetalhe(d)
      ? ProposicaoDetalhe.fromJson(mapa(d))
      : null;

  // ---- Sessoes e briefing -----------------------------------------------
  Future<List<SessaoResumo>> sessoes({
    required String de,
    required String ate,
  }) async {
    final d = mapa(
      await _http.get('$_b/sessoes', query: {'de': de, 'ate': ate}),
    );
    return listaMapas(d['items']).map(SessaoResumo.fromJson).toList();
  }

  Future<SessaoDetalhe> sessao(int id) async =>
      SessaoDetalhe.fromJson(mapa(await _http.get('$_b/sessoes/$id')));

  Future<Briefing> gerarBriefing(int sessaoId, {required bool forcar}) async =>
      Briefing.fromJson(
        mapa(
          await _http.post(
            '$_b/sessoes/$sessaoId/briefing',
            corpo: {'forcar': forcar},
            timeout: timeoutOperacaoLonga,
          ),
        ),
      );

  Future<Briefing> editarItemBriefing(
    int sessaoId,
    Map<String, dynamic> payload,
  ) async => Briefing.fromJson(
    mapa(await _http.patch('$_b/sessoes/$sessaoId/briefing', corpo: payload)),
  );

  Future<ResultadoEnvioBriefing> enviarBriefing(int sessaoId) async =>
      ResultadoEnvioBriefing.fromJson(
        mapa(await _http.post('$_b/sessoes/$sessaoId/briefing/enviar')),
      );

  /// GET binario; erros em JSON (404 NOT_FOUND, 409 CONFLICT) viram
  /// [ArquivoRemotoException] com a mensagem do servidor.
  Future<ArquivoBaixado> baixarPdfBriefing(int sessaoId) =>
      ArquivoRemoto(_client).baixar(
        '$_b/sessoes/$sessaoId/briefing/pdf',
        nomeSugerido: 'briefing-sessao-$sessaoId.pdf',
      );

  // ---- Alertas -------------------------------------------------------------
  Future<PaginaAlertas> alertas(
    AlertaFiltros f, {
    int pagina = 1,
    int limite = 30,
  }) async => PaginaAlertas.fromJson(
    mapa(
      await _http.get(
        '$_b/alertas',
        query: f.toQuery(pagina: pagina, limite: limite),
      ),
    ),
  );

  Future<void> marcarLido(int id, bool lido) async {
    await _http.patch('$_b/alertas/$id', corpo: {'lido': lido});
  }

  /// POST /alertas/ler-todos -> quantidade marcada.
  Future<int> lerTodos() async =>
      inteiro(mapa(await _http.post('$_b/alertas/ler-todos'))['marcados']);
}
