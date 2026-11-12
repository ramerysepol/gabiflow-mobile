// Painel do Supervisor — consome as MESMAS rotas da pagina web
// (/api/whatsapp/supervisor/**), que aceitam Authorization: Bearer (o
// interceptor do ApiClient injeta token e tenant).

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../demands/data/datasources/erro_api.dart';
import 'resposta_supervisor.dart';
import '../models/auditoria_models.dart';
import '../models/conversa_models.dart';
import '../models/detalhe_models.dart';
import '../models/metricas_v2_models.dart';
import '../models/resumo_models.dart';

class SupervisorDataSource {
  SupervisorDataSource(this._api);
  final ApiClient _api;

  static const _base = '/api/whatsapp/supervisor';

  Map<String, dynamic> _dados(Response<dynamic> resposta) =>
      dadosDaResposta(resposta.data, resposta.statusCode);

  Future<T> _tentar<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw ErroApi.traduzir(e);
    }
  }

  Future<ResumoSupervisor> resumo() => _tentar(() async {
    final r = await _api.get<dynamic>(_base);
    return ResumoSupervisor.fromJson(_dados(r));
  });

  Future<MetricasV2> metricasV2() => _tentar(() async {
    final r = await _api.get<dynamic>('$_base/v2-metrics');
    return MetricasV2.fromJson(_dados(r));
  });

  Future<List<PendenteResposta>> pendentes({int minutos = 15}) =>
      _tentar(() async {
        final r = await _api.get<dynamic>(
          '$_base/pending-responses',
          queryParameters: {'minutes': minutos},
        );
        return listaPendentes(_dados(r));
      });

  /// Total de conversas sob controle do bot (limit 1: so' interessa o total).
  Future<int> totalComBot() => _tentar(() async {
    final r = await _api.get<dynamic>(
      '$_base/conversations',
      queryParameters: {'bot_only': 'true', 'status': 'active', 'limit': 1},
    );
    return PaginaConversas.fromJson(_dados(r)).total;
  });

  Future<PaginaConversas> conversas(Map<String, dynamic> query) =>
      _tentar(() async {
        final r = await _api.get<dynamic>(
          '$_base/conversations',
          queryParameters: query,
        );
        return PaginaConversas.fromJson(_dados(r));
      });

  Future<DetalheConversa> detalhe(int id) => _tentar(() async {
    final r = await _api.get<dynamic>('$_base/conversations/$id');
    return DetalheConversa.fromJson(_dados(r));
  });

  Future<NotaSupervisor> adicionarNota(
    int id,
    String texto, {
    String tipo = 'note',
    bool visivelAoAtendente = false,
  }) => _tentar(() async {
    final r = await _api.post<dynamic>(
      '$_base/conversations/$id/notes',
      data: {
        'note': texto,
        'type': tipo,
        'visible_to_agent': visivelAoAtendente,
      },
    );
    final d = _dados(r);
    return NotaSupervisor.fromJson(
      Map<String, dynamic>.from((d['note'] as Map?) ?? const {}),
    );
  });

  /// Acao individual: transfer | close | reopen.
  Future<void> acaoIndividual(int id, Map<String, dynamic> corpo) =>
      _tentar(() async {
        final r = await _api.post<dynamic>(
          '$_base/conversations/$id',
          data: corpo,
        );
        _dados(r);
      });

  Future<ResultadoMassa> transferirEmMassa({
    required List<int> ids,
    required int paraUsuario,
    String? motivo,
  }) => _tentar(() async {
    final r = await _api.post<dynamic>(
      '$_base/conversations/bulk-transfer',
      data: {
        'conversation_ids': ids,
        'to_user_id': paraUsuario,
        if (motivo != null && motivo.isNotEmpty) 'reason': motivo,
      },
    );
    final d = _dados(r);
    return ResultadoMassa(
      afetadas: _n(d['transferred_count']),
      falhas: d['failed_ids'] is List ? (d['failed_ids'] as List).length : 0,
    );
  });

  Future<ResultadoMassa> reatribuirEmMassa({
    required int deUsuario,
    required String modo,
    int? paraUsuario,
    String? motivo,
  }) => _tentar(() async {
    final r = await _api.post<dynamic>(
      '$_base/conversations/bulk-reassign',
      data: {
        'from_user_id': deUsuario,
        'mode': modo,
        if (modo == 'to_user' && paraUsuario != null) 'to_user_id': paraUsuario,
        if (motivo != null && motivo.isNotEmpty) 'reason': motivo,
      },
    );
    return ResultadoMassa(afetadas: _n(_dados(r)['reassigned_count']));
  });

  Future<ResultadoMassa> encerrarEmMassa({
    required List<int> ids,
    String? motivo,
  }) => _tentar(() async {
    final r = await _api.post<dynamic>(
      '$_base/conversations/bulk-close',
      data: {
        'conversation_ids': ids,
        if (motivo != null && motivo.isNotEmpty) 'reason': motivo,
      },
    );
    return ResultadoMassa(afetadas: _n(_dados(r)['closed_count']));
  });

  /// Auto-encerramento. Com [simular] nada e' encerrado: so' devolve quantas
  /// conversas seriam afetadas.
  Future<int> autoEncerrar({
    required int dias,
    required String status,
    required bool simular,
  }) => _tentar(() async {
    final r = await _api.post<dynamic>(
      '$_base/auto-close',
      data: {'inactive_days': dias, 'status': status, 'dry_run': simular},
    );
    return _n(_dados(r)['closed_count']);
  });

  Future<PaginaAuditoria> auditoria({
    String? acao,
    DateTime? de,
    DateTime? ate,
    int limite = 25,
    int deslocamento = 0,
  }) => _tentar(() async {
    final r = await _api.get<dynamic>(
      '$_base/audit-log',
      queryParameters: {
        'limit': limite,
        'offset': deslocamento,
        if (acao != null) 'action_type': acao,
        if (de != null) 'from_date': dataParaApi(de),
        if (ate != null) 'to_date': dataParaApi(ate),
      },
    );
    return PaginaAuditoria.fromJson(_dados(r));
  });

  static int _n(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;
}

List<PendenteResposta> listaPendentes(Map<String, dynamic> d) {
  final l = d['conversations'];
  if (l is! List) return const [];
  return [
    for (final e in l)
      if (e is Map) PendenteResposta.fromJson(Map<String, dynamic>.from(e)),
  ];
}
