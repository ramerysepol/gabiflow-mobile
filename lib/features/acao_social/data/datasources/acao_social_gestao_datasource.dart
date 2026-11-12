// Gestao do modulo Acao Social: eventos (criar/editar/status), catalogo de
// especialidades, QR Code em PDF e exportacao de atendimentos. Mesmas rotas
// /api/expresso-saude/** do painel, com Bearer.

import 'package:dio/dio.dart';

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/friendly_error.dart';
import '../../domain/exportacao_atendimentos.dart';
import '../models/acao_social_models.dart';
import '../models/gestao_models.dart';
import 'acao_social_http.dart';

class AcaoSocialGestaoDataSource {
  AcaoSocialGestaoDataSource(this._api);
  final ApiClient _api;

  static const _base = '/api/expresso-saude';

  // ── Eventos ───────────────────────────────────────────────────────────────

  Future<EventoAcaoSocial> criarEvento(Map<String, dynamic> body) async {
    final r = await _api.post<dynamic>(
      '$_base/events',
      data: body,
      options: await opcoesAutenticadas(),
    );
    final d = extrairDados(r, 'criar evento');
    return EventoAcaoSocial.fromJson(d as Map<String, dynamic>);
  }

  Future<void> atualizarEvento(String id, Map<String, dynamic> body) async {
    final r = await _api.put<dynamic>(
      '$_base/events/$id',
      data: body,
      options: await opcoesAutenticadas(),
    );
    extrairDados(r, 'salvar evento');
  }

  /// QR Code/link, validade, limite e template do evento.
  Future<EventoQrConfig> obterQrConfig(String id) async {
    final r = await _api.get<dynamic>(
      '$_base/events/$id',
      options: await opcoesAutenticadas(),
    );
    return EventoQrConfig.fromJson(
      extrairDados(r, 'carregar evento') as Map<String, dynamic>,
    );
  }

  /// Templates Meta elegiveis; lista vazia quando o tenant nao usa Meta.
  Future<List<TemplateMeta>> listarTemplatesMeta() async {
    try {
      final r = await _api.get<dynamic>(
        '/api/whatsapp/templates/meta',
        options: await opcoesAutenticadas(),
      );
      final body = r.data;
      if (r.statusCode != 200 || body is! Map || body['success'] != true) {
        return const [];
      }
      final data = body['data'];
      return TemplateMeta.deRespostaJson(
        data is Map ? data['templates'] : null,
      );
    } catch (_) {
      return const [];
    }
  }

  // ── Catalogo de especialidades ────────────────────────────────────────────

  Future<List<EspecialidadeCatalogo>> listarCatalogo({
    bool apenasAtivas = false,
  }) async {
    final r = await _api.get<dynamic>(
      '$_base/especialidades',
      queryParameters: {if (apenasAtivas) 'ativo': 'true'},
      options: await opcoesAutenticadas(),
    );
    final d = extrairDados(r, 'listar especialidades');
    if (d is! List) {
      throw Exception('Resposta inesperada ao listar especialidades');
    }
    return d
        .whereType<Map<String, dynamic>>()
        .map(EspecialidadeCatalogo.fromJson)
        .toList(growable: false);
  }

  Future<void> criarEspecialidade({
    required String nome,
    required String categoria,
    required int ordem,
    required bool ativo,
  }) async {
    final r = await _api.post<dynamic>(
      '$_base/especialidades',
      data: {
        'nome': nome,
        'categoria': categoria,
        'ordem': ordem,
        'ativo': ativo,
      },
      options: await opcoesAutenticadas(),
    );
    extrairDados(r, 'criar especialidade');
  }

  /// PUT parcial: so os campos enviados mudam (slug nunca e' editavel).
  Future<void> atualizarEspecialidade(
    String id,
    Map<String, dynamic> campos,
  ) async {
    final r = await _api.put<dynamic>(
      '$_base/especialidades/$id',
      data: campos,
      options: await opcoesAutenticadas(),
    );
    extrairDados(r, 'atualizar especialidade');
  }

  Future<void> excluirEspecialidade(String id) async {
    final r = await _api.delete<dynamic>(
      '$_base/especialidades/$id',
      options: await opcoesAutenticadas(),
    );
    extrairDados(r, 'excluir especialidade');
  }

  // ── Arquivos ──────────────────────────────────────────────────────────────

  /// GET /atendimentos/export -> CSV (;) ou XLSX, igual ao painel.
  Future<ArquivoBaixado> exportarAtendimentos({
    required String eventoId,
    String? especialidadeId,
    required FormatoExportacao formato,
  }) async {
    final auth = await opcoesAutenticadas();
    try {
      final r = await _api.get<List<int>>(
        '$_base/atendimentos/export',
        queryParameters: consultaExportacao(
          eventoId: eventoId,
          especialidadeId: especialidadeId,
          formato: formato,
        ),
        options: auth.copyWith(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      return await gravarTemporario(r, 'atendimentos.${formato.codigo}');
    } on ArquivoRemotoException {
      rethrow;
    } catch (e) {
      throw ArquivoRemotoException(
        'Não foi possível exportar: ${mensagemAmigavel(e)}',
      );
    }
  }

  /// POST /qrcode-pdf {eventoId} -> PDF com o QR Code do evento.
  Future<ArquivoBaixado> baixarQrCodePdf(String eventoId, String tag) async {
    final auth = await opcoesAutenticadas();
    try {
      final r = await _api.post<List<int>>(
        '$_base/qrcode-pdf',
        data: {'eventoId': eventoId},
        options: auth.copyWith(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 90),
          headers: {...?auth.headers, 'Accept': 'application/pdf'},
        ),
      );
      return await gravarTemporario(r, 'qrcode-expresso-saude-$tag.pdf');
    } on ArquivoRemotoException {
      rethrow;
    } catch (e) {
      throw ArquivoRemotoException(
        'Não foi possível gerar o PDF: ${mensagemAmigavel(e)}',
      );
    }
  }
}
