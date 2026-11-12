// Templates da Meta: /api/whatsapp/templates (+ /meta/{sync,submit,delete,
// upload-handle}), /api/ai/enhance-template e /api/whatsapp/analyze-template.
import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/storage_service.dart';
import '../domain/template_logica.dart';
import 'envelope_http.dart';
import 'gestao_http.dart';

class ResultadoMelhoria {
  const ResultadoMelhoria(this.texto, this.variaveisPerdidas);
  final String texto;
  final List<String> variaveisPerdidas;
}

class TemplatesDataSource {
  TemplatesDataSource(this._h, this._api);
  final GestaoHttp _h;
  final ApiClient _api;

  static const _base = '/api/whatsapp';

  Future<List<TemplateMeta>> listar() async {
    final env = await _h.get('$_base/templates', query: {'source': 'meta'});
    final d = env['data'];
    final lista = d is List ? d : (d is Map ? d['templates'] : null);
    return [
      if (lista is List)
        for (final t in lista)
          if (t is Map) TemplateMeta.fromJson(t.cast<String, dynamic>()),
    ];
  }

  Future<String> sincronizar() async {
    final env = await _h.post('$_base/templates/meta/sync', {'force': false});
    return resumoSincronizacao(dadosDe(env));
  }

  Future<void> excluir(TemplateMeta t) async {
    await _h.delete(
      '$_base/templates/meta/delete',
      corpo: {
        if (t.id != null) 'templateId': t.id,
        'templateName': t.nomeParaExcluir,
      },
    );
  }

  /// Envia o arquivo do cabecalho e devolve o handle exigido pela Meta.
  Future<String> enviarMidiaCabecalho({
    required String caminho,
    required String nomeArquivo,
    required String formato,
    required String mime,
  }) async {
    final token = await StorageService.getAccessToken();
    final tenant = await StorageService.getTenantConfig();
    final partes = mime.split('/');
    final form = FormData.fromMap({
      'type': formato.toLowerCase(),
      'file': await MultipartFile.fromFile(
        caminho,
        filename: nomeArquivo,
        contentType: DioMediaType(partes[0], partes[1]),
      ),
    });
    final r = await _api.post<dynamic>(
      '$_base/templates/meta/upload-handle',
      data: form,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'X-Tenant-ID': tenant?['subdomain'] as String? ?? '',
        },
      ),
    );
    final b = interpretarEnvelope(r.data, r.statusCode);
    if (b['success'] != true) {
      throw GestaoErro(mensagemDoCorpo(b, r.statusCode), status: r.statusCode);
    }
    final handle = dadosDe(b)['handle']?.toString();
    if (handle == null || handle.isEmpty) {
      throw const GestaoErro('A Meta não devolveu o identificador da mídia');
    }
    return handle;
  }

  /// POST /templates/meta/submit — EFEITO REAL: envia para aprovacao na Meta.
  Future<void> enviarParaAprovacao(Map<String, dynamic> corpo) async {
    final env = await _h.post(
      '$_base/templates/meta/submit',
      corpo,
      aceitaFalha: true,
    );
    if (env['success'] == true) return;
    final diag = env['diagnostics'];
    final extra = diag is List && diag.isNotEmpty ? '\n${diag.join('\n')}' : '';
    throw GestaoErro('${env['error'] ?? 'Erro ao criar template'}$extra');
  }

  /// POST /api/ai/enhance-template
  Future<ResultadoMelhoria> melhorarComIa(
    String texto,
    String categoria,
  ) async {
    final env = await _h.post('/api/ai/enhance-template', {
      'text': texto,
      'category': categoria,
      'tone': 'profissional',
    });
    final d = dadosDe(env);
    final perdidas = d['missingVariables'];
    return ResultadoMelhoria(
      '${d['enhanced'] ?? texto}',
      d['variablesPreserved'] == false && perdidas is List
          ? [for (final v in perdidas) '$v']
          : const [],
    );
  }

  /// POST /analyze-template — falha silenciosa (null) como na web.
  Future<AnaliseRisco?> analisarRisco(String texto, String categoria) async {
    final env = await _h.post('$_base/analyze-template', {
      'text': texto,
      'category': categoria,
    }, aceitaFalha: true);
    if (env['success'] != true) return null;
    final a = dadosDe(env)['analysis'];
    return a is Map ? AnaliseRisco.fromJson(a.cast<String, dynamic>()) : null;
  }
}
