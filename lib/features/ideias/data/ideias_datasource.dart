// Acesso às rotas WEB de ideias (não existem rotas /api/mobile para o módulo).
// Elas aceitam `Authorization: Bearer` (extractJWTToken no servidor), que o
// ApiClient já envia. O ApiClient aceita 4xx como resposta normal e 5xx lança
// DioException: ambos viram [ErroApi] com a mensagem do envelope.

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../demands/data/datasources/erro_api.dart';
import 'models/analise_motor.dart';
import 'models/ideia.dart';

class SugestaoIdeia {
  final String titulo;
  final String descricao;
  const SugestaoIdeia(this.titulo, this.descricao);
}

class ProposicaoLeveGerada {
  final String titulo;
  final String ementa;
  final int? projetoId;
  final String? avisoSimilar;
  const ProposicaoLeveGerada(
    this.titulo,
    this.ementa,
    this.projetoId,
    this.avisoSimilar,
  );
}

class IdeiaDetalhe {
  final Ideia ideia;
  final AnaliseMotor? analise;
  const IdeiaDetalhe(this.ideia, this.analise);
}

class IdeiasDataSource {
  IdeiasDataSource(this._api);

  final ApiClient _api;
  static const _base = '/api/ai/ideias';

  /// IA leva tempo (a rota web tem maxDuration 60/120 s).
  static final _esperaIa = Options(
    receiveTimeout: const Duration(seconds: 130),
  );

  Future<dynamic> _dados(Future<Response<Map<String, dynamic>>> req) async {
    try {
      final r = await req;
      final corpo = r.data;
      final status = r.statusCode ?? 0;
      if (corpo == null) throw const ErroApi('Resposta vazia do servidor');
      if (corpo['success'] == false || status >= 400) {
        throw ErroApi(
          corpo['error']?.toString() ?? 'Erro desconhecido',
          status: status,
          codigo: corpo['code']?.toString(),
        );
      }
      return corpo['data'];
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Map<String, dynamic> _obj(dynamic d) {
    if (d is! Map) throw const ErroApi('Resposta inesperada do servidor');
    return Map<String, dynamic>.from(d);
  }

  static const limitePagina = 100;

  /// Uma página (limit=100, como a web); o status é filtrado no servidor.
  Future<List<Ideia>> listar({String? status, int page = 1}) async {
    final d = await _dados(
      _api.get<Map<String, dynamic>>(
        _base,
        queryParameters: {
          'limit': limitePagina,
          'page': page,
          if (status != null && status != 'todos') 'status': status,
        },
      ),
    );
    if (d is! List) return const [];
    return d.whereType<Map<String, dynamic>>().map(Ideia.fromJson).toList();
  }

  Future<IdeiaDetalhe> detalhe(int id) async {
    final m = _obj(await _dados(_api.get<Map<String, dynamic>>('$_base/$id')));
    final a = m['analise'];
    return IdeiaDetalhe(
      Ideia.fromJson(m),
      a is Map ? AnaliseMotor.fromJson(Map<String, dynamic>.from(a)) : null,
    );
  }

  Future<Ideia> criar(Map<String, dynamic> corpo) async => Ideia.fromJson(
    _obj(await _dados(_api.post<Map<String, dynamic>>(_base, data: corpo))),
  );

  Future<Ideia> editar(int id, Map<String, dynamic> corpo) async =>
      Ideia.fromJson(
        _obj(
          await _dados(
            _api.patch<Map<String, dynamic>>('$_base/$id', data: corpo),
          ),
        ),
      );

  /// acao: aprovar | arquivar | restaurar | reabrir.
  Future<Ideia> aplicarAcao(int id, String acao) async => Ideia.fromJson(
    _obj(
      await _dados(
        _api.patch<Map<String, dynamic>>('$_base/$id', data: {'acao': acao}),
      ),
    ),
  );

  Future<void> excluir(int id) async {
    await _dados(_api.delete<Map<String, dynamic>>('$_base/$id'));
  }

  /// voto: 1, -1 ou 0 (remove). Devolve os contadores recalculados.
  Future<({int pos, int neg, int? meu})> votar(int id, int voto) async {
    final m = _obj(
      await _dados(
        _api.post<Map<String, dynamic>>(
          '$_base/$id/voto',
          data: {'voto': voto},
        ),
      ),
    );
    final meu = m['meu_voto'];
    return (
      pos: int.tryParse('${m['votos_positivos']}') ?? 0,
      neg: int.tryParse('${m['votos_negativos']}') ?? 0,
      meu: meu == null ? null : int.tryParse('$meu'),
    );
  }

  /// Motor de Constitucionalidade sobre a ideia salva.
  Future<AnaliseMotor> analisar(int ideiaId) async => AnaliseMotor.fromJson(
    _obj(
      await _dados(
        _api.post<Map<String, dynamic>>(
          '$_base/analisar',
          data: {'ideia_id': ideiaId},
          options: _esperaIa,
        ),
      ),
    ),
  );

  Future<List<SugestaoIdeia>> sugerir({
    required String tema,
    required String esfera,
    String descricao = '',
  }) async {
    final m = _obj(
      await _dados(
        _api.post<Map<String, dynamic>>(
          '$_base/sugerir',
          data: {
            'tema': tema.trim(),
            'esfera': esfera,
            'descricao': descricao.trim(),
          },
          options: _esperaIa,
        ),
      ),
    );
    final lista = m['sugestoes'];
    if (lista is! List) return const [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map(
          (s) => SugestaoIdeia(
            (s['titulo'] ?? '').toString(),
            (s['descricao'] ?? '').toString(),
          ),
        )
        .toList();
  }

  /// Gera Indicação/Requerimento/Moção/Discurso (POST /api/ai/proposicoes) e
  /// vincula ao projeto/ideia no servidor.
  Future<ProposicaoLeveGerada> gerarLeve({
    required Ideia ideia,
    required String tipo,
    AnaliseMotor? analise,
  }) async {
    final m = _obj(
      await _dados(
        _api.post<Map<String, dynamic>>(
          '/api/ai/proposicoes',
          data: {
            'tema': ideia.tema ?? ideia.titulo,
            'descricao': ideia.descricao ?? ideia.titulo,
            'esfera': ideia.esfera == 'senado' ? 'federal' : ideia.esfera,
            'tipo': tipo,
            'ideia_legislativa_id': ideia.id,
            if (analise != null)
              'analise_motor': {
                'tipo_recomendado': analise.tipoRecomendado,
                'mensagem_assessor': analise.mensagemAssessor,
                'motivo_conversao': analise.motivoConversao,
              },
          },
          options: Options(receiveTimeout: const Duration(seconds: 150)),
        ),
      ),
    );
    return ProposicaoLeveGerada(
      (m['titulo'] ?? '').toString(),
      (m['ementa'] ?? '').toString(),
      m['projeto_id'] == null ? null : int.tryParse('${m['projeto_id']}'),
      m['aviso_similar']?.toString(),
    );
  }
}
