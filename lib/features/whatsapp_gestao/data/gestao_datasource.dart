// Endpoints da gestao do WhatsApp (todos rotas web /api/whatsapp/**).
import 'dart:convert';

import 'package:dio/dio.dart';

import '../domain/campanha_logica.dart';
import 'gestao_http.dart';
import 'models/campanha_models.dart';
import 'models/estatisticas_models.dart';
import 'models/gastos_models.dart';

class GestaoDataSource {
  GestaoDataSource(this._h);
  final GestaoHttp _h;

  static const _base = '/api/whatsapp';

  // ── Hub ──────────────────────────────────────────────────────────────────

  /// GET /api/whatsapp/stats?period=today
  Future<Map<String, dynamic>> statsHoje() async =>
      dadosDe(await _h.get('$_base/stats', query: {'period': 'today'}));

  /// GET /api/whatsapp/templates?source=meta — a web aceita lista direta ou
  /// {templates: [...]}.
  Future<List<Map<String, dynamic>>> templatesMeta() async {
    final env = await _h.get('$_base/templates', query: {'source': 'meta'});
    final d = env['data'];
    final lista = d is List ? d : (d is Map ? d['templates'] : null);
    return (lista as List? ?? [])
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<ResumoHub> resumoHub() async {
    final stats = await statsHoje();
    int? aprovados;
    try {
      aprovados = (await templatesMeta())
          .where((t) => t['meta_status'] == 'APPROVED')
          .length;
    } catch (_) {
      aprovados = null; // a web tambem segue sem o contador
    }
    return ResumoHub.fromStats(stats, aprovados);
  }

  /// Templates Meta APROVADOS, ja com os components decodificados.
  Future<List<TemplateCampanha>> templatesAprovados() async {
    final saida = <TemplateCampanha>[];
    for (final t in await templatesMeta()) {
      if (t['meta_status'] != 'APPROVED') continue;
      var comps = t['meta_components'] ?? t['components'];
      if (comps is String) {
        try {
          comps = jsonDecode(comps);
        } catch (_) {
          comps = null;
        }
      }
      saida.add(TemplateCampanha.fromJson(t, comps is List ? comps : const []));
    }
    return saida;
  }

  // ── Campanhas ────────────────────────────────────────────────────────────

  Future<PaginaCampanhas> campanhas({
    String? status,
    int limite = 30,
    int offset = 0,
  }) async {
    final env = await _h.get(
      '$_base/campaigns',
      query: {
        if (status != null) 'status': status,
        'limit': limite,
        'offset': offset,
      },
    );
    return PaginaCampanhas.fromData(dadosDe(env));
  }

  /// [logsLimite] pede so' uma pagina de logs (0 = so' o resumo). Servidor
  /// antigo ignora os parametros e devolve todos os logs: quem chama confere.
  Future<DetalheCampanha> detalhe(
    int id, {
    int? logsLimite,
    int logsDeslocamento = 0,
  }) async => DetalheCampanha.fromData(
    dadosDe(
      await _h.get(
        '$_base/campaigns/$id',
        query: logsLimite == null
            ? null
            : {'logs_limit': logsLimite, 'logs_offset': logsDeslocamento},
      ),
    ),
  );

  /// PATCH /campaigns/[id] — status e/ou agendada_para (so admin/gestor).
  Future<void> atualizar(
    int id, {
    String? status,
    DateTime? agendadaPara,
  }) async {
    await _h.patch('$_base/campaigns/$id', {
      if (status != null) 'status': status,
      if (agendadaPara != null)
        'agendada_para': agendadaPara.toUtc().toIso8601String(),
    });
  }

  /// GET /verify-meta-credentials — null quando ok; senao o motivo.
  Future<String?> verificarMeta() async {
    final env = await _h.get(
      '$_base/verify-meta-credentials',
      aceitaFalha: true,
    );
    if (env['success'] == true) return null;
    final motivos = env['reasons'];
    if (env['eligible'] == false && motivos is List && motivos.isNotEmpty) {
      return 'Conta Meta não elegível: ${motivos.first}';
    }
    return env['error']?.toString() ?? 'Credenciais Meta não configuradas';
  }

  /// POST /campaigns/validate-numbers (Z-API). Devolve telefones SEM WhatsApp.
  Future<List<String>> numerosSemWhatsapp(List<String> telefones) async {
    final invalidos = <String>[];
    for (var i = 0; i < telefones.length; i += 1000) {
      final lote = telefones.sublist(
        i,
        i + 1000 > telefones.length ? telefones.length : i + 1000,
      );
      final d = dadosDe(
        await _h.post('$_base/campaigns/validate-numbers', {'phones': lote}),
      );
      for (final r in (d['results'] as List? ?? [])) {
        if (r is Map && r['valid'] == false && r['error'] == null) {
          invalidos.add(r['phone']?.toString() ?? '');
        }
      }
    }
    return invalidos;
  }

  /// Cria a campanha (rascunho ou agendada) — POST /campaigns.
  Future<int> criarCampanha({
    required String nome,
    String descricao = '',
    required int totalDestinatarios,
    required int totalValidos,
    DateTime? agendadaPara,
    Map<String, dynamic>? payloadAgendado,
    int? templateId,
  }) async {
    final env = await _h.post('$_base/campaigns', {
      'nome': nome,
      'descricao': descricao,
      if (templateId != null) 'template_id': templateId,
      'total_destinatarios': totalDestinatarios,
      'total_validos': totalValidos,
      if (agendadaPara == null) 'status': 'rascunho',
      if (agendadaPara != null) ...{
        'agendada_para': agendadaPara.toUtc().toIso8601String(),
        'payload_agendado': payloadAgendado,
      },
    });
    return (dadosDe(env)['id'] as num).toInt();
  }

  /// Dispara AGORA: POST /campaigns/[id]/process.
  Future<ResultadoProcessamento> processar(
    int id,
    Map<String, dynamic> corpo,
  ) async {
    final env = await _h.post('$_base/campaigns/$id/process', corpo);
    return ResultadoProcessamento.fromData(dadosDe(env));
  }

  /// Dispara AGORA. Se o servidor recusar/falhar de forma definitiva, a
  /// campanha (que ja existe) e' cancelada para nao ficar "em andamento" com
  /// zero envios; falha de rede/timeout NAO cancela (o envio pode ter comecado).
  Future<ResultadoProcessamento> iniciarEnvio(
    int id,
    Map<String, dynamic> corpo,
  ) async {
    try {
      return await processar(id, corpo);
    } catch (e) {
      if (!falhaDefinitivaDeEnvio(e)) rethrow;
      String fim;
      try {
        await atualizar(id, status: 'cancelada');
        fim = 'A campanha foi cancelada.';
      } catch (_) {
        fim = 'Não foi possível cancelá-la: confira em Campanhas.';
      }
      throw GestaoErro('${textoErro(e)} $fim');
    }
  }

  // ── Estatisticas / uso / gastos ──────────────────────────────────────────

  Future<Estatisticas> estatisticas(String periodo) async =>
      Estatisticas.fromData(
        dadosDe(
          await _h.get('$_base/estatisticas', query: {'periodo': periodo}),
        ),
      );

  Future<RelatorioUso> relatorioUso(int dias) async => RelatorioUso.fromData(
    dadosDe(await _h.get('$_base/usage-report', query: {'periodo': dias})),
  );

  Future<GastosMeta> gastos(String inicio, String fim) async =>
      GastosMeta.fromEnvelope(
        await _h.get(
          '$_base/meta-costs',
          query: {'start': inicio, 'end': fim, 'granularity': 'DAILY'},
          aceitaFalha: true,
        ),
      );

  /// POST /meta-analytics/enable — habilita o Template Analytics na WABA.
  Future<void> habilitarAnalytics() async {
    await _h.post('$_base/meta-analytics/enable', const <String, dynamic>{});
  }
}

/// Corpo do /process e do payload agendado (mesmos campos da web).
Map<String, dynamic> corpoEnvio({
  required TemplateCampanha template,
  required List<Destinatario> destinatarios,
  String? midiaUrl,
}) {
  final fmt = midiaDoCabecalho(template.componentes);
  final chave = chaveUrlMidia(fmt);
  return {
    'recipients': destinatariosParaEnvio(destinatarios),
    'templateName': template.nomeMeta,
    'templateLanguage': template.idioma,
    'templateComponents': template.componentes,
    if (chave != null && midiaUrl != null && midiaUrl.isNotEmpty)
      chave: midiaUrl,
  };
}

/// Resposta de recusa/erro do servidor (nao timeout nem queda de conexao).
bool falhaDefinitivaDeEnvio(Object e) =>
    e is GestaoErro ||
    (e is DioException && e.type == DioExceptionType.badResponse);
