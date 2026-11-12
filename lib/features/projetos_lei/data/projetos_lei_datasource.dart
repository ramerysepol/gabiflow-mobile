import 'package:dio/dio.dart';

import '../../../core/arquivos/arquivo_remoto.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/friendly_error.dart';
import '../domain/erro_servidor.dart';
import '../domain/gerar_leve_logica.dart';
import '../domain/json_ler.dart';
import '../domain/tramitacao_oficial.dart';
import '../domain/paginacao_servidor.dart';
import 'projeto_lei_models.dart';

/// Falha de negocio ou de rede com mensagem pronta para a tela.
class ErroProjetosLei implements Exception {
  const ErroProjetosLei(
    this.mensagem, {
    this.status,
    this.continuaNoServidor = false,
  });
  final String mensagem;
  final int? status;

  /// Timeout de recebimento ou 502/504/524: o servidor segue trabalhando.
  final bool continuaNoServidor;
  @override
  String toString() => mensagem;
}

/// Acesso as rotas WEB de projetos de lei (/api/ai/projetos-lei/**), que
/// aceitam o Bearer do app. Formato: `{success, data}` ou `{success:false,
/// error}`; algumas validacoes devolvem so `{error}`.
class ProjetosLeiDataSource {
  ProjetosLeiDataSource(this._api);
  final ApiClient _api;

  static const _base = '/api/ai/projetos-lei';

  /// Extrai `data` do envelope ou lanca [ErroProjetosLei].
  Object? desembrulhar(Response<dynamic> r) {
    final d = r.data;
    final status = r.statusCode ?? 0;
    if (d is Map) {
      final falhou = d['success'] == false || status >= 400;
      if (falhou) {
        throw ErroProjetosLei(
          texto(d['error']) ?? texto(d['message']) ?? _padrao(status),
          status: status,
        );
      }
      return d.containsKey('data') ? d['data'] : d;
    }
    if (status >= 400) throw ErroProjetosLei(_padrao(status), status: status);
    return d;
  }

  static String _padrao(int status) {
    if (status == 401) return 'Sessão expirada. Entre novamente.';
    if (status == 403) return 'Você não tem permissão para esta ação.';
    if (status == 404) return 'Projeto não encontrado.';
    if (status == 429) return 'Muitas tentativas seguidas. Aguarde um minuto.';
    return 'Não foi possível concluir (erro $status).';
  }

  Future<T> _proteger<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on ErroProjetosLei {
      rethrow;
    } catch (e) {
      throw erroDe(e);
    }
  }

  /// Converte falha técnica em erro com a mensagem do servidor quando houver
  /// (5xx com `{error}`/`{details}`), senão a frase amigável.
  static ErroProjetosLei erroDe(Object e) {
    if (e is DioException) {
      final status = e.response?.statusCode;
      final continua =
          e.type == DioExceptionType.receiveTimeout ||
          statusIndicaServidorContinua(status);
      final msg = mensagemDoServidor(e.response?.data);
      return ErroProjetosLei(
        msg ?? mensagemAmigavel(e),
        status: status,
        continuaNoServidor: continua,
      );
    }
    return ErroProjetosLei(mensagemAmigavel(e));
  }

  static const limitePagina = 100;

  /// Itens da página + `pagination` do servidor (nulo em servidor antigo).
  Future<({List<ProjetoLeiResumo> itens, PaginacaoServidor? paginacao})>
  listarPagina({String? status, int page = 1}) => _proteger(() async {
    final r = await _api.get<dynamic>(
      '$_base/save',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        'limit': limitePagina,
        'page': page,
      },
    );
    final itens = listaMapas(
      desembrulhar(r),
    ).map(ProjetoLeiResumo.fromJson).toList();
    return (itens: itens, paginacao: PaginacaoServidor.fromBody(r.data));
  });

  Future<List<ProjetoLeiResumo>> listar({String? status, int page = 1}) async =>
      (await listarPagina(status: status, page: page)).itens;

  Future<ProjetoLeiDetalhe> detalhe(int id) => _proteger(() async {
    final r = await _api.get<dynamic>('$_base/$id');
    final m = mapa(desembrulhar(r));
    if (m == null) throw const ErroProjetosLei('Projeto não encontrado.');
    return ProjetoLeiDetalhe.fromJson(m);
  });

  /// PATCH com versionamento no servidor (status, numero, tema, projeto_json,
  /// motivo). O servidor re-renderiza o HTML quando o projeto_json muda.
  Future<void> atualizar(int id, Map<String, dynamic> patch) =>
      _proteger(() async {
        final r = await _api.patch<dynamic>('$_base/$id', data: patch);
        desembrulhar(r);
      });

  Future<void> excluir(int id) => _proteger(() async {
    final r = await _api.delete<dynamic>('$_base/$id');
    desembrulhar(r);
  });

  Future<List<RevisaoProjeto>> revisoes(int id) => _proteger(() async {
    final r = await _api.get<dynamic>('$_base/$id/revisoes');
    return listaMapas(desembrulhar(r)).map(RevisaoProjeto.fromJson).toList();
  });

  Future<void> restaurarRevisao(int id, int versao) => _proteger(() async {
    final r = await _api.post<dynamic>(
      '$_base/$id/revisoes',
      data: {'versao': versao},
    );
    desembrulhar(r);
  });

  Future<ArquivoBaixado> baixarPdf(int id) => ArquivoRemoto(_api).baixar(
    '$_base/$id/pdf',
    nomeSugerido: 'projeto-lei-$id.pdf',
    timeout: const Duration(seconds: 120),
  );

  /// Perguntas de esclarecimento (4 a 6) antes de gerar.
  Future<List<PerguntaEsclarecimento>> perguntas(DadosProjeto d) =>
      _proteger(() async {
        final r = await _api.post<dynamic>(
          '$_base/clarify',
          data: d.paraJson(),
          options: Options(receiveTimeout: const Duration(seconds: 90)),
        );
        final m = mapa(desembrulhar(r));
        return listaMapas(m?['perguntas'])
            .map(PerguntaEsclarecimento.fromJson)
            .where((p) => p.pergunta.isNotEmpty)
            .toList();
      });

  /// Motor de Constitucionalidade (AnaliseConstitucional).
  Future<Map<String, dynamic>> analisarMotor(DadosProjeto d) =>
      _proteger(() async {
        final r = await _api.post<dynamic>(
          '/api/ai/motor-constitucionalidade',
          data: {
            'tema': d.tema.trim(),
            'descricao': d.descricao.trim(),
            'esfera': d.esfera,
            'cargo': d.cargo,
          },
          options: Options(receiveTimeout: const Duration(seconds: 90)),
        );
        final m = mapa(desembrulhar(r));
        if (m == null) throw const ErroProjetosLei('Análise indisponível.');
        return m;
      });

  /// Ideia de origem (GET /api/ai/ideias/:id, permissao ideas:list).
  Future<Map<String, dynamic>> ideia(int id) => _proteger(() async {
    final r = await _api.get<dynamic>('/api/ai/ideias/$id');
    final m = mapa(desembrulhar(r));
    if (m == null) throw const ErroProjetosLei('Ideia não encontrada.');
    return m;
  });

  /// Salva o resultado da geracao; devolve o id criado.
  Future<int> salvar({
    required DadosProjeto dados,
    required List<Map<String, String>> respostas,
    required Map<String, dynamic> resultado,
  }) => _proteger(() async {
    final r = await _api.post<dynamic>(
      '$_base/save',
      data: {
        ...dados.paraJson(),
        if (dados.ideiaId != null) 'ideia_id': dados.ideiaId,
        'respostas_clarificacao': respostas,
        'result': resultado,
      },
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    final id = inteiro(mapa(desembrulhar(r))?['id']);
    if (id == null)
      throw const ErroProjetosLei('O servidor não devolveu o id.');
    return id;
  });

  /// Proposicao leve no lugar do PL (POST /api/ai/proposicoes, projects:create).
  Future<ProposicaoLeveGerada> gerarLeve(Map<String, dynamic> corpo) =>
      _proteger(() async {
        final r = await _api.post<dynamic>(
          '/api/ai/proposicoes',
          data: corpo,
          options: Options(receiveTimeout: const Duration(seconds: 150)),
        );
        final m = mapa(desembrulhar(r));
        if (m == null) throw const ErroProjetosLei('Resposta vazia.');
        return ProposicaoLeveGerada.fromJson(m);
      });

  /// Situacao e tramitacoes da proposicao vinculada (legislativo:view).
  Future<TramitacaoOficial> tramitacaoOficial(int proposicaoId) => _proteger(
    () async {
      final r = await _api.get<dynamic>(
        '/api/mobile/legislativo/proposicoes/$proposicaoId',
      );
      final m = mapa(desembrulhar(r));
      if (m == null) throw const ErroProjetosLei('Proposição não encontrada.');
      return TramitacaoOficial.fromJson(m);
    },
  );
}
