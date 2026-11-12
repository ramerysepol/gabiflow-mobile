// API mobile de Emendas (/api/mobile/emendas/**). Mesmo corpo e `data` das
// rotas web em /api/emendas/**. O ApiClient aceita 4xx como resposta normal
// (validateStatus < 500): o envelope {success:false} é convertido em [ErroApi].

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/erro_detalhes.dart';
import '../domain/filtros_destinacao.dart';
import '../domain/tipos_anexo.dart';
import 'models/destinacao_detalhe_modelos.dart';
import 'models/destinacao_modelos.dart';
import 'models/painel_modelos.dart';

class EmendasDataSource {
  EmendasDataSource(this._api);

  final ApiClient _api;
  static const base = '/api/mobile/emendas';

  static const _esperaLonga = Duration(seconds: 90);

  dynamic _dados(Response<Map<String, dynamic>> r) {
    final corpo = r.data;
    final status = r.statusCode ?? 0;
    if (corpo == null) throw Exception('Resposta vazia do servidor');
    if (corpo['success'] == false || status >= 400) {
      throw ErroApiDetalhes.deCorpo(corpo, status);
    }
    return corpo['data'];
  }

  Map<String, dynamic> _obj(Response<Map<String, dynamic>> r) {
    final d = _dados(r);
    if (d is! Map) throw Exception('Resposta inesperada do servidor');
    return Map<String, dynamic>.from(d);
  }

  // ── Painel ───────────────────────────────────────────────────────────────

  Future<KpisEmendas> kpis({int? ano, String? esfera}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/kpis',
      queryParameters: {
        if (ano != null) 'ano': ano,
        if (esfera != null) 'esfera': esfera,
      },
    );
    return KpisEmendas.fromJson(_obj(r));
  }

  Future<MapaEmendas> mapa({int? ano}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/mapa',
      queryParameters: {if (ano != null) 'ano': ano},
    );
    return MapaEmendas.fromJson(_obj(r));
  }

  /// Radar resumido, sem IA (resposta rápida). 409 RADAR_NAO_CONFIGURADO vira
  /// [ErroApi] com `codigo`.
  Future<RadarResumo> radar({int? ano}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/radar',
      queryParameters: {'semIa': '1', if (ano != null) 'ano': ano},
      options: Options(receiveTimeout: _esperaLonga),
    );
    return RadarResumo.fromJson(_obj(r));
  }

  Future<OpcoesEmendas> opcoes() async {
    final r = await _api.get<Map<String, dynamic>>('$base/opcoes');
    return OpcoesEmendas.fromJson(_obj(r));
  }

  // ── Destinações ──────────────────────────────────────────────────────────

  Future<ListaDestinacoes> listar(FiltrosDestinacao f) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/destinacoes',
      queryParameters: f.toQuery(),
    );
    return ListaDestinacoes.fromJson(_obj(r));
  }

  Future<DestinacaoDetalhe> detalhe(int id) async {
    final r = await _api.get<Map<String, dynamic>>('$base/destinacoes/$id');
    return DestinacaoDetalhe.fromJson(_obj(r));
  }

  Future<DestinacaoDetalhe> atualizar(
    int id,
    Map<String, dynamic> campos,
  ) async {
    final r = await _api.patch<Map<String, dynamic>>(
      '$base/destinacoes/$id',
      data: campos,
    );
    return DestinacaoDetalhe.fromJson(_obj(r));
  }

  Future<void> excluir(int id) async {
    _dados(await _api.delete<Map<String, dynamic>>('$base/destinacoes/$id'));
  }

  /// POST /emendas/:emendaId/destinacoes. 409 SALDO_INSUFICIENTE vira
  /// [ErroApi] com `codigo`; reenviar com `forcar: true` para registrar.
  Future<DestinacaoDetalhe> criar(
    int emendaId,
    Map<String, dynamic> corpo,
  ) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$base/$emendaId/destinacoes',
      data: corpo,
    );
    return DestinacaoDetalhe.fromJson(_obj(r));
  }

  Future<void> comentar(
    int id,
    String texto, {
    bool visivelPublico = false,
  }) async {
    _dados(
      await _api.post<Map<String, dynamic>>(
        '$base/destinacoes/$id/comentarios',
        data: {'texto': texto, 'visivelPublico': visivelPublico},
      ),
    );
  }

  Future<PreviaAviso> previaAviso(int id, String status) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/destinacoes/$id/aviso/previa',
      queryParameters: {'status': status},
    );
    return PreviaAviso.fromJson(_obj(r));
  }

  /// Muda o status; com aviso, o servidor envia o WhatsApp (pode demorar).
  Future<DestinacaoDetalhe> mudarStatus(
    int id,
    Map<String, dynamic> corpo,
  ) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$base/destinacoes/$id/status',
      data: corpo,
      options: Options(receiveTimeout: _esperaLonga),
    );
    return DestinacaoDetalhe.fromJson(_obj(r));
  }

  // ── Documentos ───────────────────────────────────────────────────────────

  Future<void> anexarDocumento(
    int id, {
    required String caminho,
    required String tipo,
    required bool publico,
  }) async {
    final nome = caminho.split('/').last;
    final form = FormData.fromMap({
      'arquivo': await MultipartFile.fromFile(
        caminho,
        filename: nome,
        contentType: _mimeDe(nome),
      ),
      'tipo': tipo,
      if (publico) 'publico': 'true',
    });
    _dados(
      await _api.post<Map<String, dynamic>>(
        '$base/destinacoes/$id/documentos',
        data: form,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: _esperaLonga,
          receiveTimeout: _esperaLonga,
        ),
      ),
    );
  }

  Future<void> alterarVisibilidade(int id, int docId, bool publico) async {
    _dados(
      await _api.patch<Map<String, dynamic>>(
        '$base/destinacoes/$id/documentos/$docId',
        data: {'publico': publico},
      ),
    );
  }

  Future<void> excluirDocumento(int id, int docId) async {
    _dados(
      await _api.delete<Map<String, dynamic>>(
        '$base/destinacoes/$id/documentos/$docId',
      ),
    );
  }

  // ── Prazos (pela emenda) ─────────────────────────────────────────────────

  Future<void> criarPrazo(int emendaId, Map<String, dynamic> corpo) async {
    _dados(
      await _api.post<Map<String, dynamic>>(
        '$base/$emendaId/prazos',
        data: corpo,
      ),
    );
  }

  Future<void> atualizarPrazo(
    int emendaId,
    int prazoId,
    Map<String, dynamic> campos,
  ) async {
    _dados(
      await _api.patch<Map<String, dynamic>>(
        '$base/$emendaId/prazos/$prazoId',
        data: campos,
      ),
    );
  }

  Future<void> excluirPrazo(int emendaId, int prazoId) async {
    _dados(
      await _api.delete<Map<String, dynamic>>(
        '$base/$emendaId/prazos/$prazoId',
      ),
    );
  }

  /// MIME explícito (tipos que o servidor aceita; ver tipos_anexo.dart).
  static DioMediaType _mimeDe(String nome) {
    final mime = mimeAnexoDe(nome) ?? 'application/octet-stream';
    final partes = mime.split('/');
    return DioMediaType(partes[0], partes[1]);
  }
}
