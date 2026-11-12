// Configuracao do bot: as mesmas rotas da pagina web settings/whatsapp-bot.
//   GET/POST /api/whatsapp/ai/bot            (campos do bot)
//   GET/PUT  /api/whatsapp/ai/bot/config     (IA e transferencia)
//   GET/POST/PUT/DELETE /api/whatsapp/ai/bot/knowledge
//   GET /api/whatsapp/ai/bot/stats, POST /api/whatsapp/ai/bot/chat
import '../domain/bot_logica.dart';
import 'gestao_http.dart';
import 'permissao_erro.dart';

typedef LeituraBot = ({
  Map<String, dynamic> bot,
  Map<String, dynamic> ia,
  List<({String valor, String rotulo, List<(String, String)> modelos})>
  provedores,
  bool apiKeyConfigurada,
  List<ArtigoConhecimento> artigos,
});

typedef ResumoBot = ({
  int conversasHoje,
  int tokensHoje,
  int conversasMes,
  int tokensMes,
});

typedef RespostaTeste = ({
  String resposta,
  int tokens,
  List<String> fontes,
  int ms,
});

class BotDataSource {
  BotDataSource(this._h);
  final GestaoHttp _h;

  static const _base = '/api/whatsapp/ai/bot';
  static const _perm = 'settings:whatsapp_bot';

  Future<T> _p<T>(Future<T> Function() f) => comMensagem403(f, _perm);

  Future<LeituraBot> ler() => _p(() async {
    final r = await Future.wait([
      _h.get(_base),
      _h.get('$_base/config'),
      _h.get('$_base/knowledge'),
    ]);
    final bot = dadosDe(r[0]);
    final cfg = dadosDe(r[1]);
    final ia = cfg['config'] is Map
        ? (cfg['config'] as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final provs =
        <({String valor, String rotulo, List<(String, String)> modelos})>[
          if (cfg['providers'] is List)
            for (final p in cfg['providers'] as List)
              if (p is Map)
                (
                  valor: '${p['value']}',
                  rotulo: '${p['label']}',
                  modelos: [
                    if (p['models'] is List)
                      for (final m in p['models'] as List)
                        if (m is Map) ('${m['value']}', '${m['label']}'),
                  ],
                ),
        ];
    final k = r[2]['data'];
    final lista = k is List ? k : (k is Map ? k['knowledge'] : null);
    return (
      bot: bot,
      ia: ia,
      provedores: provs,
      apiKeyConfigurada: ia['apiKeyConfigured'] == true,
      artigos: [
        if (lista is List)
          for (final e in lista)
            if (e is Map)
              ArtigoConhecimento.fromJson(e.cast<String, dynamic>()),
      ],
    );
  });

  /// POST /ai/bot so com os campos alterados.
  Future<void> salvarBot(Map<String, dynamic> corpo) =>
      _p(() => _h.post(_base, corpo));

  /// PUT /ai/bot/config so com os campos alterados.
  Future<void> salvarIa(Map<String, dynamic> corpo) =>
      _p(() => _h.put('$_base/config', corpo));

  Future<void> criarArtigo(Map<String, dynamic> corpo) =>
      _p(() => _h.post('$_base/knowledge', corpo));

  Future<void> editarArtigo(Map<String, dynamic> corpo) =>
      _p(() => _h.put('$_base/knowledge', corpo));

  Future<void> excluirArtigo(int id) =>
      _p(() => _h.delete('$_base/knowledge', query: {'id': id}));

  Future<ResumoBot> resumo() => _p(() async {
    final d = dadosDe(await _h.get('$_base/stats'));
    int n(dynamic v) => int.tryParse('${v ?? 0}') ?? 0;
    final hoje = d['hoje'] is Map
        ? d['hoje'] as Map
        : const <String, dynamic>{};
    final res = d['resumo'] is Map
        ? d['resumo'] as Map
        : const <String, dynamic>{};
    return (
      conversasHoje: n(hoje['conversas']),
      tokensHoje: n(hoje['tokens']),
      conversasMes: n(res['totalConversas']),
      tokensMes: n(res['totalTokens']),
    );
  });

  Future<RespostaTeste> testar(String mensagem) => _p(() async {
    final d = dadosDe(await _h.post('$_base/chat', {'message': mensagem}));
    final dbg = d['debug'] is Map
        ? d['debug'] as Map
        : const <String, dynamic>{};
    final usados = dbg['knowledgeUsed'];
    return (
      resposta: '${d['resposta'] ?? ''}',
      tokens: int.tryParse('${dbg['tokensUsados'] ?? 0}') ?? 0,
      fontes: [
        if (usados is List)
          for (final k in usados)
            if (k is Map) '${k['titulo'] ?? 'ID:${k['id']}'}',
      ],
      ms: int.tryParse('${dbg['tempoResposta'] ?? 0}') ?? 0,
    );
  });
}
