// Configuracao do bot (web: app/dashboard/settings/whatsapp-bot). Logica pura:
// campos editaveis, normalizacao da leitura, diff (so o que o usuario mudou)
// e corpo de cada rota. Campos que o app nao conhece nunca entram no corpo.
import 'dart:convert';

/// Qual rota recebe o campo: POST /ai/bot ou PUT /ai/bot/config.
enum GrupoBot { bot, ia }

enum TipoCampoBot { texto, numero, decimal, booleano, lista, dias, hora }

class CampoBot {
  const CampoBot(
    this.id,
    this.escrita,
    this.rotulo,
    this.grupo,
    this.tipo, {
    this.anulavel = false,
  });

  /// Nome na leitura (snake_case, igual ao banco) e chave do estado de edicao.
  final String id;

  /// Nome do campo no corpo da escrita (a web usa camelCase na rota de IA).
  final String escrita;
  final String rotulo;
  final GrupoBot grupo;
  final TipoCampoBot tipo;

  /// Aceita null explicito (ex.: desligar o encerramento automatico).
  final bool anulavel;
}

const List<CampoBot> camposBot = [
  CampoBot(
    'nome_bot',
    'nome_bot',
    'Nome do bot',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'mensagem_boas_vindas',
    'mensagem_boas_vindas',
    'Mensagem de boas-vindas',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'resposta_padrao',
    'resposta_padrao',
    'Resposta padrão',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'mensagem_fora_horario',
    'mensagem_fora_horario',
    'Mensagem fora do horário',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'mensagem_encaminhar_agente',
    'mensagem_encaminhar_agente',
    'Mensagem ao encaminhar para atendente',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'horario_inicio',
    'horario_inicio',
    'Início do atendimento',
    GrupoBot.bot,
    TipoCampoBot.hora,
  ),
  CampoBot(
    'horario_fim',
    'horario_fim',
    'Fim do atendimento',
    GrupoBot.bot,
    TipoCampoBot.hora,
  ),
  CampoBot(
    'dias_semana',
    'dias_semana',
    'Dias de atendimento',
    GrupoBot.bot,
    TipoCampoBot.dias,
  ),
  CampoBot(
    'responder_fora_horario',
    'responder_fora_horario',
    'Responder fora do horário',
    GrupoBot.bot,
    TipoCampoBot.booleano,
  ),
  CampoBot(
    'auto_responder_saudacao',
    'auto_responder_saudacao',
    'Responder saudações',
    GrupoBot.bot,
    TipoCampoBot.booleano,
  ),
  CampoBot(
    'auto_encaminhar_demanda',
    'auto_encaminhar_demanda',
    'Encaminhar demandas automaticamente',
    GrupoBot.bot,
    TipoCampoBot.booleano,
  ),
  CampoBot(
    'tempo_espera_agente',
    'tempo_espera_agente',
    'Espera pelo atendente (min)',
    GrupoBot.bot,
    TipoCampoBot.numero,
  ),
  CampoBot(
    'auto_close_inactive_minutes',
    'auto_close_inactive_minutes',
    'Encerrar por inatividade (min)',
    GrupoBot.bot,
    TipoCampoBot.numero,
    anulavel: true,
  ),
  CampoBot(
    'auto_close_message',
    'auto_close_message',
    'Mensagem de encerramento',
    GrupoBot.bot,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'provider',
    'provider',
    'Provedor de IA',
    GrupoBot.ia,
    TipoCampoBot.texto,
  ),
  CampoBot('model', 'model', 'Modelo', GrupoBot.ia, TipoCampoBot.texto),
  CampoBot(
    'system_prompt',
    'systemPrompt',
    'Instruções do bot',
    GrupoBot.ia,
    TipoCampoBot.texto,
  ),
  CampoBot(
    'temperature',
    'temperature',
    'Temperatura',
    GrupoBot.ia,
    TipoCampoBot.decimal,
  ),
  CampoBot(
    'max_tokens',
    'maxTokens',
    'Máximo de tokens',
    GrupoBot.ia,
    TipoCampoBot.numero,
  ),
  CampoBot(
    'contexto_mensagens',
    'contextoMensagens',
    'Mensagens de contexto',
    GrupoBot.ia,
    TipoCampoBot.numero,
  ),
  CampoBot(
    'transfer_keywords',
    'transferKeywords',
    'Palavras que transferem para humano',
    GrupoBot.ia,
    TipoCampoBot.lista,
  ),
  CampoBot(
    'transfer_after_failures',
    'transferAfterFailures',
    'Transferir após falhas',
    GrupoBot.ia,
    TipoCampoBot.numero,
  ),
  CampoBot(
    'transfer_message',
    'transferMessage',
    'Mensagem de transferência',
    GrupoBot.ia,
    TipoCampoBot.texto,
  ),
];

CampoBot? campoBotPorId(String id) =>
    camposBot.where((c) => c.id == id).firstOrNull;

dynamic _json(dynamic v) {
  if (v is String) {
    try {
      return jsonDecode(v);
    } catch (_) {
      return null;
    }
  }
  return v;
}

/// Converte o valor cru do servidor para o tipo do campo (postgres devolve
/// decimal como texto, time como "08:00:00", jsonb as vezes como string).
dynamic normalizarValorBot(CampoBot c, dynamic cru) {
  if (cru == null) return null;
  switch (c.tipo) {
    case TipoCampoBot.texto:
      return cru.toString();
    case TipoCampoBot.numero:
      return cru is num ? cru.toInt() : int.tryParse('$cru');
    case TipoCampoBot.decimal:
      return cru is num ? cru.toDouble() : double.tryParse('$cru');
    case TipoCampoBot.booleano:
      return cru is bool ? cru : cru.toString() == 'true';
    case TipoCampoBot.hora:
      final s = cru.toString();
      return s.length >= 5 ? s.substring(0, 5) : s;
    case TipoCampoBot.lista:
      final l = _json(cru);
      return l is List ? [for (final e in l) '$e'] : <String>[];
    case TipoCampoBot.dias:
      final l = _json(cru);
      return l is List
          ? ([for (final e in l) int.tryParse('$e') ?? -1]
              ..removeWhere((e) => e < 0))
          : <int>[];
  }
}

/// Valores atuais dos campos conhecidos, lidos de [bot] (GET /ai/bot) e de
/// [ia] (GET /ai/bot/config -> data.config). Campo ausente fica fora do mapa.
Map<String, dynamic> lerValoresBot(
  Map<String, dynamic> bot,
  Map<String, dynamic> ia,
) {
  final r = <String, dynamic>{};
  for (final c in camposBot) {
    final fonte = c.grupo == GrupoBot.bot ? bot : ia;
    if (fonte.containsKey(c.id)) r[c.id] = normalizarValorBot(c, fonte[c.id]);
  }
  return r;
}

/// Campos que vieram do servidor e o app nao edita (preservados: nunca
/// entram em nenhum corpo de escrita). Exclui metadados triviais.
List<String> camposDesconhecidosBot(Map<String, dynamic> cru) {
  const ignorados = {
    'id',
    'ativo',
    'created_at',
    'updated_at',
    'criado_em',
    'atualizado_em',
    'api_key_encrypted',
    'apiKeyConfigured',
    'apiKeyMasked',
    'modo',
  };
  final conhecidos = camposBot.map((c) => c.id).toSet();
  return [
    for (final k in cru.keys)
      if (!conhecidos.contains(k) && !ignorados.contains(k)) k,
  ];
}

bool valoresIguaisBot(dynamic a, dynamic b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  if (a is num && b is num) return (a - b).abs() < 1e-9;
  return a == b;
}

class MudancaBot {
  const MudancaBot(this.campo, this.antes, this.depois);
  final CampoBot campo;
  final dynamic antes;
  final dynamic depois;
}

/// So o que difere. Ordem estavel (a da lista de campos).
List<MudancaBot> calcularMudancasBot(
  Map<String, dynamic> original,
  Map<String, dynamic> editado,
) {
  return [
    for (final c in camposBot)
      if (editado.containsKey(c.id) &&
          !valoresIguaisBot(original[c.id], editado[c.id]))
        MudancaBot(c, original[c.id], editado[c.id]),
  ];
}

/// Corpo da rota do [grupo] so com as mudancas dele, nos nomes da escrita.
/// Texto vazio nunca e enviado (a rota usa COALESCE e o web tambem so manda
/// o que existe); numero invalido e descartado antes pela validacao.
Map<String, dynamic> corpoDoGrupoBot(
  List<MudancaBot> mudancas,
  GrupoBot grupo, {
  String? chaveApiNova,
}) {
  final corpo = <String, dynamic>{
    for (final m in mudancas)
      if (m.campo.grupo == grupo) m.campo.escrita: m.depois,
  };
  if (grupo == GrupoBot.ia && chaveApiNova != null) {
    corpo['apiKey'] = chaveApiNova;
  }
  return corpo;
}

/// A rota ignora chaves que nao comecem com sk- ou sejam curtas; avisamos antes.
bool chaveApiValida(String s) => s.startsWith('sk-') && s.length > 20;

/// Validacao dos valores editados. Devolve a primeira mensagem de erro.
String? validarMudancasBot(List<MudancaBot> ms) {
  for (final m in ms) {
    final v = m.depois;
    final id = m.campo.id;
    if (v == null && !m.campo.anulavel)
      return '${m.campo.rotulo}: valor inválido.';
    if (m.campo.tipo == TipoCampoBot.texto &&
        v is String &&
        v.trim().isEmpty &&
        id != 'system_prompt') {
      return '${m.campo.rotulo}: não pode ficar vazio.';
    }
    if (id == 'temperature' && (v is! num || v < 0 || v > 1)) {
      return 'Temperatura deve ficar entre 0 e 1.';
    }
    if (id == 'max_tokens' && (v is! num || v < 100 || v > 4000)) {
      return 'Máximo de tokens deve ficar entre 100 e 4000.';
    }
    if (id == 'contexto_mensagens' && (v is! num || v < 1 || v > 20)) {
      return 'Mensagens de contexto deve ficar entre 1 e 20.';
    }
    if (id == 'transfer_after_failures' && (v is! num || v < 1 || v > 10)) {
      return 'Transferir após falhas deve ficar entre 1 e 10.';
    }
    if (id == 'auto_close_inactive_minutes' && v is num && v < 0) {
      return 'Minutos de inatividade não pode ser negativo.';
    }
    if (id == 'dias_semana' && v is List && v.isEmpty) {
      return 'Selecione ao menos um dia de atendimento.';
    }
  }
  return null;
}

/// Texto curto de um valor para a tela de confirmacao.
String descreverValorBot(CampoBot c, dynamic v) {
  if (v == null) return c.anulavel ? 'desligado' : '—';
  if (v is bool) return v ? 'sim' : 'não';
  if (v is List) {
    if (c.tipo == TipoCampoBot.dias) {
      return v.map((d) => rotuloDiaCurto(d as int)).join(', ');
    }
    return v.isEmpty ? '(vazio)' : v.join(', ');
  }
  final s = '$v';
  if (c.id == 'system_prompt' || s.length > 90) {
    return s.length > 90 ? '${s.substring(0, 90)}…' : s;
  }
  return s;
}

const _dias = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
String rotuloDiaCurto(int d) => d >= 0 && d < 7 ? _dias[d] : '$d';

// ── Base de conhecimento ──────────────────────────────────────────────────

const categoriasConhecimento = <(String, String)>[
  ('institucional', 'Institucional'),
  ('solicitacao', 'Solicitação'),
  ('financeiro', 'Financeiro'),
  ('legislacao', 'Legislação'),
  ('suporte', 'Suporte'),
  ('informacoes', 'Informações'),
  ('faq', 'FAQ'),
  ('parlamentar', 'Parlamentar'),
  ('servicos', 'Serviços'),
  ('contato', 'Contato'),
  ('projetos', 'Projetos'),
  ('transparencia', 'Transparência'),
  ('eventos', 'Eventos'),
  ('conquistas', 'Conquistas'),
  ('equipe', 'Equipe'),
  ('outros', 'Outros'),
];

String rotuloCategoria(String k) =>
    categoriasConhecimento
        .where((c) => c.$1 == k)
        .map((c) => c.$2)
        .firstOrNull ??
    k;

class ArtigoConhecimento {
  const ArtigoConhecimento({
    required this.id,
    required this.categoria,
    required this.titulo,
    required this.conteudo,
    required this.tags,
    required this.prioridade,
    required this.ativo,
    required this.consultas,
  });
  final int id;
  final String categoria;
  final String titulo;
  final String conteudo;
  final List<String> tags;
  final int prioridade;
  final bool ativo;
  final int consultas;

  factory ArtigoConhecimento.fromJson(Map<String, dynamic> j) {
    final t = _json(j['tags']);
    return ArtigoConhecimento(
      id: int.tryParse('${j['id']}') ?? 0,
      categoria: '${j['categoria'] ?? 'outros'}',
      titulo: '${j['titulo'] ?? ''}',
      conteudo: '${j['conteudo'] ?? ''}',
      tags: t is List ? [for (final e in t) '$e'] : const [],
      prioridade: int.tryParse('${j['prioridade'] ?? 0}') ?? 0,
      ativo: j['ativo'] != false,
      consultas: int.tryParse('${j['vezes_consultada'] ?? 0}') ?? 0,
    );
  }
}

/// Corpo do PUT de artigo: id + somente o que mudou (a rota usa COALESCE).
/// null = nada mudou.
Map<String, dynamic>? corpoEdicaoArtigo(
  ArtigoConhecimento a, {
  required String categoria,
  required String titulo,
  required String conteudo,
  required List<String> tags,
  required int prioridade,
  required bool ativo,
}) {
  final c = <String, dynamic>{
    if (categoria != a.categoria) 'categoria': categoria,
    if (titulo != a.titulo) 'titulo': titulo,
    if (conteudo != a.conteudo) 'conteudo': conteudo,
    if (!valoresIguaisBot(tags, a.tags)) 'tags': tags,
    if (prioridade != a.prioridade) 'prioridade': prioridade,
    if (ativo != a.ativo) 'ativo': ativo,
  };
  return c.isEmpty ? null : {'id': a.id, ...c};
}

List<String> tagsDeTexto(String s) => [
  for (final t in s.split(','))
    if (t.trim().isNotEmpty) t.trim(),
];
