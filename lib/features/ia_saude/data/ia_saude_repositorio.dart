import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/alerta_ia.dart';
import '../domain/saldo_ia.dart';

/// Falha de uma chamada, com texto pronto para mostrar quando couber.
class IaSaudeErro implements Exception {
  IaSaudeErro(this.mensagem, {this.status, this.retryAfter});
  final String mensagem;
  final int? status;

  /// Cabeçalho `Retry-After` (segundos) do 429.
  final String? retryAfter;

  /// O servidor respondeu de propósito que não há o que mostrar (sem sessão,
  /// sem permissão ou rota inexistente). Qualquer outra falha é passageira.
  bool get semConteudoDefinitivo =>
      status == 401 || status == 403 || status == 404;

  @override
  String toString() => mensagem;
}

/// Resultado do teste real das chaves (GET /api/ai/diagnostico).
class ResultadoDiagnostico {
  const ResultadoDiagnostico({required this.problemas, required this.total});
  final int problemas;
  final int total;
}

/// Rotas: /api/mobile/ai/saude, /api/mobile/ai/saldos e /api/ai/diagnostico
/// (esta aceita Bearer). Nunca registra corpo nem chave de API.
class IaSaudeRepositorio {
  IaSaudeRepositorio(this._api);
  final ApiClient _api;

  static const _caminhoSaude = '/api/mobile/ai/saude';
  static const _caminhoSaldos = '/api/mobile/ai/saldos';
  static const _caminhoDiagnostico = '/api/ai/diagnostico';

  Future<SaudeIa> saude() async {
    final r = await _chamar(() => _api.get<dynamic>(_caminhoSaude));
    final data = _data(r);
    if (data == null) throw IaSaudeErro('Resposta inesperada.');
    return SaudeIa.deJson(data);
  }

  Future<List<ChaveSaldoIa>> saldos() async {
    final r = await _chamar(() => _api.get<dynamic>(_caminhoSaldos));
    return ChaveSaldoIa.listaDeData(_data(r));
  }

  /// `saldoInformadoUsd: null` para de acompanhar. [limiteUsd] nulo = automático.
  Future<List<ChaveSaldoIa>> salvarSaldo({
    required String origem,
    required String provedor,
    required double? saldoUsd,
    double? limiteUsd,
  }) async {
    final r = await _chamar(
      () => _api.put<dynamic>(
        _caminhoSaldos,
        data: {
          'origem': origem,
          'provedor': provedor,
          'saldoInformadoUsd': saldoUsd,
          'alertaAbaixoDeUsd': saldoUsd == null ? null : limiteUsd,
        },
      ),
    );
    return ChaveSaldoIa.listaDeData(_data(r));
  }

  Future<ResultadoDiagnostico> diagnosticar() async {
    final r = await _chamar(() => _api.get<dynamic>(_caminhoDiagnostico));
    final chaves = _data(r)?['chaves'];
    final lista = <AlertaIa>[
      if (chaves is List)
        for (final c in chaves)
          if (c is Map) AlertaIa.deJson(Map<String, dynamic>.from(c)),
    ];
    final problemas = lista.where((a) => a.situacao.eProblema).length;
    return ResultadoDiagnostico(problemas: problemas, total: lista.length);
  }

  Map<String, dynamic>? _data(Response<dynamic> r) {
    final corpo = r.data;
    if (corpo is! Map) return null;
    final d = corpo['data'];
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  /// Converte qualquer resposta que não seja sucesso em [IaSaudeErro]
  /// (o ApiClient entrega 4xx como resposta normal).
  Future<Response<dynamic>> _chamar(
    Future<Response<dynamic>> Function() chamada,
  ) async {
    final Response<dynamic> r;
    try {
      r = await chamada();
    } on DioException catch (e) {
      throw IaSaudeErro(
        'Não foi possível falar com o servidor.',
        status: e.response?.statusCode,
      );
    }
    final status = r.statusCode ?? 0;
    final corpo = r.data;
    if (status >= 400 || (corpo is Map && corpo['success'] == false)) {
      final erro = corpo is Map && corpo['error'] is String
          ? (corpo['error'] as String).trim()
          : '';
      throw IaSaudeErro(
        erro.isEmpty ? 'Não foi possível concluir (erro $status).' : erro,
        status: status,
        retryAfter: r.headers.value('retry-after'),
      );
    }
    if (corpo is! Map) {
      throw IaSaudeErro('Resposta inesperada.', status: status);
    }
    return r;
  }
}
