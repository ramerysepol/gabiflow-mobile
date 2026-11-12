// Integracoes do WhatsApp: chaves da API externa e status dos numeros
// (web: app/dashboard/whatsapp/integrations/page.tsx e components/whatsapp/settings).

const List<(String, String, String)> permissoesChave = [
  ('send_message', 'Enviar mensagem', 'Envio de mensagens individuais'),
  ('send_bulk', 'Envio em massa', 'Criação e execução de campanhas'),
  ('read_conversations', 'Ler conversas', 'Leitura de conversas e mensagens'),
  ('manage_webhooks', 'Gerenciar webhooks', 'Registrar e gerenciar webhooks'),
];

String rotuloPermissaoChave(String id) =>
    permissoesChave.where((p) => p.$1 == id).map((p) => p.$2).firstOrNull ?? id;

class ChaveApi {
  const ChaveApi({
    required this.id,
    required this.nome,
    required this.prefixo,
    required this.permissoes,
    required this.limitePorMin,
    required this.ativa,
    this.ultimoUso,
    this.expiraEm,
    this.requisicoes = 0,
    this.webhooks = 0,
  });
  final String id;
  final String nome;
  final String prefixo;
  final List<String> permissoes;
  final int limitePorMin;
  final bool ativa;
  final String? ultimoUso;
  final String? expiraEm;
  final int requisicoes;

  /// Quantidade de webhooks da chave (lista /keys devolve webhookCount).
  final int webhooks;

  /// Aceita snake_case e camelCase, como a web.
  factory ChaveApi.fromJson(Map<String, dynamic> j) {
    final status = j['status']?.toString();
    final perms = j['permissions'];
    return ChaveApi(
      id: '${j['id']}',
      nome: '${j['name'] ?? ''}',
      prefixo: '${j['key_prefix'] ?? j['apiKeyPrefix'] ?? ''}',
      permissoes: perms is List ? [for (final p in perms) '$p'] : const [],
      limitePorMin:
          int.tryParse('${j['rate_limit'] ?? j['rateLimit'] ?? 60}') ?? 60,
      ativa: status != null ? status == 'active' : j['active'] != false,
      ultimoUso: (j['last_used_at'] ?? j['lastUsedAt'])?.toString(),
      expiraEm: (j['expires_at'] ?? j['expiresAt'])?.toString(),
      requisicoes:
          int.tryParse('${j['request_count'] ?? j['requestCount'] ?? 0}') ?? 0,
      webhooks:
          int.tryParse('${j['webhookCount'] ?? j['webhook_count'] ?? 0}') ?? 0,
    );
  }
}

/// Corpo de POST /api/external/whatsapp/keys (null = invalido -> [erro]).
({Map<String, dynamic>? corpo, String? erro}) montarCorpoChave({
  required String nome,
  required String descricao,
  required Set<String> permissoes,
  required int limitePorMin,
  DateTime? expiraEm,
}) {
  if (nome.trim().isEmpty)
    return (corpo: null, erro: 'Informe um nome para a chave.');
  if (permissoes.isEmpty)
    return (corpo: null, erro: 'Selecione ao menos uma permissão.');
  if (limitePorMin < 1)
    return (corpo: null, erro: 'O limite por minuto deve ser maior que zero.');
  return (
    corpo: {
      'name': nome.trim(),
      'description': descricao.trim().isEmpty ? null : descricao.trim(),
      'permissions': permissoes.toList(),
      'rateLimit': limitePorMin,
      if (expiraEm != null) 'expiresAt': expiraEm.toUtc().toIso8601String(),
    },
    erro: null,
  );
}

/// Chave recem-criada: o texto completo so aparece uma vez.
class ChaveCriada {
  const ChaveCriada(this.chave, this.nome);
  final String chave;
  final String nome;

  factory ChaveCriada.fromData(Map<String, dynamic> d, String nome) =>
      ChaveCriada('${d['apiKey'] ?? d['raw_key'] ?? ''}', nome);
}

class NumeroMeta {
  const NumeroMeta(
    this.id,
    this.telefone,
    this.nome,
    this.qualidade,
    this.status,
  );
  final String id;
  final String telefone;
  final String nome;
  final String qualidade;
  final String status;

  factory NumeroMeta.fromJson(Map<String, dynamic> j) => NumeroMeta(
    '${j['id']}',
    '${j['displayPhoneNumber'] ?? ''}',
    '${j['verifiedName'] ?? ''}',
    '${j['qualityRating'] ?? 'UNKNOWN'}',
    '${j['status'] ?? ''}',
  );
}

String rotuloQualidadeNumero(String q) => switch (q.toUpperCase()) {
  'GREEN' => 'Qualidade alta',
  'YELLOW' => 'Qualidade média',
  'RED' => 'Qualidade baixa',
  _ => 'Qualidade desconhecida',
};

String rotuloStatusNumero(String s) => switch (s.toUpperCase()) {
  'CONNECTED' => 'Conectado',
  'DISCONNECTED' => 'Desconectado',
  'FLAGGED' => 'Sinalizado',
  'RESTRICTED' => 'Restrito',
  '' => '—',
  _ => s,
};

/// "5571999998888" -> "+55 (71) 99999-8888"; outros formatos voltam como vieram.
String formatarTelefoneNumero(String raw) {
  final d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.length == 13 && d.startsWith('55')) {
    return '+55 (${d.substring(2, 4)}) ${d.substring(4, 9)}-${d.substring(9)}';
  }
  return raw.isEmpty ? '—' : raw;
}

class StatusZapi {
  const StatusZapi({
    this.configurada = false,
    this.conectada = false,
    this.telefone,
    this.nome,
  });
  final bool configurada;
  final bool conectada;
  final String? telefone;
  final String? nome;

  factory StatusZapi.fromData(Map<String, dynamic> d) => StatusZapi(
    configurada: d['configured'] == true,
    conectada: d['connected'] == true,
    telefone: d['phoneNumber']?.toString(),
    nome: d['displayName']?.toString(),
  );
}

/// O servidor so' deixa o papel `admin` listar, criar e revogar chaves da API
/// externa (/api/external/whatsapp/keys responde 403 para os demais).
bool podeGerenciarChaves(String? papel) => papel == 'admin';
