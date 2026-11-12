// IA Auto-Aprendiz: /api/whatsapp/ai/{analytics,improvements,
// knowledge/drafts/**,learning/clusters}.
import '../domain/aprendizado_logica.dart';
import 'gestao_http.dart';

class AprendizadoDataSource {
  AprendizadoDataSource(this._h);
  final GestaoHttp _h;

  static const _base = '/api/whatsapp/ai';

  static List<Map<String, dynamic>> _lista(Map<String, dynamic> env) {
    final d = env['data'];
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) e.cast<String, dynamic>(),
    ];
  }

  Future<IndicadoresIa> indicadores() async =>
      IndicadoresIa.fromData(dadosDe(await _h.get('$_base/analytics')));

  Future<List<RascunhoConhecimento>> rascunhos() async => [
    for (final j in _lista(
      await _h.get('$_base/knowledge/drafts', query: {'status': 'draft'}),
    ))
      RascunhoConhecimento.fromJson(j),
  ];

  Future<List<ClusterPerguntas>> clusters() async => [
    for (final j in _lista(
      await _h.get('$_base/learning/clusters', query: {'status': 'ready'}),
    ))
      ClusterPerguntas.fromJson(j),
  ];

  Future<List<MelhoriaSugerida>> melhorias() async => [
    for (final j in _lista(await _h.get('$_base/improvements')))
      MelhoriaSugerida.fromJson(j),
  ];

  Future<void> aprovar(int id, String conteudo) async {
    await _h.post('$_base/knowledge/drafts/$id/approve', {
      'conteudo': conteudo,
    });
  }

  Future<void> rejeitar(int id, String motivo) async {
    await _h.post('$_base/knowledge/drafts/$id/reject', {'notes': motivo});
  }

  Future<void> gerarRascunhos() async {
    await _h.post('$_base/knowledge/drafts/generate', {'limit': 15});
  }

  Future<void> executarAnalise() async {
    await _h.post('$_base/improvements', const <String, dynamic>{});
  }

  // ── Bot: so ligar/desligar ──────────────────────────────────────────────

  /// GET /api/whatsapp/ai/bot -> data.ativo (data.enabled e legado: ignorado).
  Future<bool> botAtivo() async =>
      dadosDe(await _h.get('$_base/bot'))['ativo'] == true;

  /// POST /api/whatsapp/ai/bot {ativo} — o servidor preserva os demais campos.
  Future<void> definirBotAtivo(bool ativo) async {
    await _h.post('$_base/bot', {'ativo': ativo});
  }
}
