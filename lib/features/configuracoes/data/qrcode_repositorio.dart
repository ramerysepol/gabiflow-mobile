import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/arquivos/arquivo_remoto.dart';
import '../../../core/media/midia_destino.dart';
import '../../../core/network/api_client.dart';
import '../domain/qrcode_modelos.dart';
import 'config_http.dart';

/// Rotas WEB (Bearer): /api/qrcode/list, /generate, /export-pdf e
/// /api/whatsapp/templates/meta. Todas as /api/qrcode/* exigem
/// `system:config` no servidor (o hub web usa `settings:qrcode`).
class QrcodeRepositorio {
  QrcodeRepositorio(this._api);
  final ApiClient _api;

  Future<List<QrcodeEvento>> listar() async {
    final r = await executar(() => _api.get<dynamic>('/api/qrcode/list'));
    final data = corpoOk(r, 'Erro ao carregar os QR Codes')['data'];
    if (data is! List) return const [];
    return [
      for (final d in data)
        if (d is Map) QrcodeEvento.fromJson(Map<String, dynamic>.from(d)),
    ];
  }

  /// Cria o QR Code do evento e devolve o item (link pronto para desenhar).
  Future<QrcodeEvento> gerar({
    required String evento,
    required String tag,
    required int validadeDias,
    int? maxUso,
    TemplateMeta? template,
  }) async {
    final r = await executar(
      () => _api.post<dynamic>(
        '/api/qrcode/generate',
        data: {
          'eventName': evento.trim(),
          'eventTag': formatarTagEvento(tag),
          'validityDays': validadeDias,
          'maxUsage': ?maxUso,
          if (template != null) ...{
            'templateName': template.nome,
            'templateLanguage': template.idioma,
          },
        },
      ),
    );
    final data = corpoOk(r, 'Não foi possível gerar o QR Code')['data'];
    if (data is! Map) throw ConfigErro('Resposta inesperada do servidor.');
    final m = Map<String, dynamic>.from(data);
    m['id'] = m['tokenId'];
    m['status'] = 'ativo';
    return QrcodeEvento.fromJson(m);
  }

  /// Templates Meta aprovados com até 1 variável. Lista vazia quando o
  /// gabinete não usa a Meta (a web também some com o campo).
  Future<List<TemplateMeta>> templatesMeta() async {
    try {
      final r = await _api.get<dynamic>('/api/whatsapp/templates/meta');
      final d = r.data;
      final lista = d is Map && d['data'] is Map
          ? (d['data'] as Map)['templates']
          : null;
      if (lista is! List) return const [];
      final out = <TemplateMeta>[];
      for (final t in lista) {
        if (t is! Map || t['status'] != 'APPROVED') continue;
        if (_variaveis(t) > 1) continue;
        out.add(TemplateMeta('${t['name']}', '${t['language'] ?? 'pt_BR'}'));
      }
      return out;
    } on DioException {
      return const [];
    }
  }

  static int _variaveis(Map<dynamic, dynamic> t) {
    final comps = t['components'];
    if (comps is! List) return 0;
    for (final c in comps) {
      if (c is Map && '${c['type']}'.toUpperCase() == 'BODY') {
        return RegExp(
          r'\{\{\s*\d+\s*\}\}',
        ).allMatches('${c['text'] ?? ''}').length;
      }
    }
    return 0;
  }

  /// PDF do QR Code (POST /export-pdf) salvo na pasta temporária.
  Future<ArquivoBaixado> baixarPdf(QrcodeEvento q) async {
    final res = await executar(
      () => _api.post<dynamic>(
        '/api/qrcode/export-pdf',
        data: {'tokenId': q.id},
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 90),
        ),
      ),
    );
    final bytes = res.data;
    if (res.statusCode != 200 || bytes is! List<int> || !ehPdf(bytes)) {
      throw ConfigErro(_motivo(bytes) ?? 'Não foi possível gerar o PDF.');
    }
    final nome = nomeArquivoSeguro(
      'qrcode-${q.tag}.pdf',
      mime: 'application/pdf',
    );
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$nome');
    await f.writeAsBytes(bytes, flush: true);
    return ArquivoBaixado(f, nome, 'application/pdf');
  }

  static String? _motivo(dynamic corpo) {
    if (corpo is! List<int> || corpo.isEmpty) return null;
    try {
      final j = jsonDecode(utf8.decode(corpo));
      if (j is Map && j['error'] is String) return j['error'] as String;
    } catch (_) {}
    return null;
  }
}
