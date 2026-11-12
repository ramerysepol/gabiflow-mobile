/// Um QR Code de evento (GET /api/qrcode/list). O link público de cadastro
/// vem pronto do servidor em [urlCadastro].
class QrcodeEvento {
  const QrcodeEvento({
    required this.id,
    required this.evento,
    required this.tag,
    required this.expiraEm,
    required this.maxUso,
    required this.usos,
    required this.status,
    required this.urlCadastro,
    required this.urlSorteio,
    required this.templateMeta,
  });

  final String id;
  final String evento;
  final String tag;
  final DateTime? expiraEm;
  final int? maxUso;
  final int usos;

  /// ativo | expirado | esgotado | inativo
  final String status;
  final String urlCadastro;
  final String? urlSorteio;
  final String? templateMeta;

  bool get ativo => status == 'ativo';

  String get rotuloStatus => switch (status) {
    'ativo' => 'Ativo',
    'expirado' => 'Expirado',
    'esgotado' => 'Esgotado',
    'inativo' => 'Inativo',
    _ => 'Desconhecido',
  };

  String get usoTexto => '$usos / ${maxUso ?? '∞'}';

  factory QrcodeEvento.fromJson(Map<String, dynamic> j) => QrcodeEvento(
    id: '${j['id'] ?? j['tokenId']}',
    evento: '${j['eventName'] ?? ''}',
    tag: '${j['eventTag'] ?? ''}',
    expiraEm: DateTime.tryParse('${j['expiresAt']}')?.toLocal(),
    maxUso: j['maxUsage'] is num ? (j['maxUsage'] as num).toInt() : null,
    usos: j['usageCount'] is num ? (j['usageCount'] as num).toInt() : 0,
    status: '${j['status'] ?? 'ativo'}',
    urlCadastro: '${j['qrUrl'] ?? ''}',
    urlSorteio: j['raffleUrl']?.toString(),
    templateMeta: j['templateMetaName']?.toString(),
  );
}

/// Template Meta aprovado, com no máximo 1 variável (regra da web).
class TemplateMeta {
  const TemplateMeta(this.nome, this.idioma);
  final String nome;
  final String idioma;
}

/// Formata a tag como a web: minúsculas, só [a-z0-9_-].
String formatarTagEvento(String v) =>
    v.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '');

/// Validade em dias: 0 = ilimitado; 1–30 (limites do servidor).
String? validarValidadeDias(int? dias) {
  if (dias == null) return 'Informe a validade em dias.';
  if (dias < 0 || dias > 30)
    return 'A validade vai de 1 a 30 dias (0 = ilimitado).';
  return null;
}

/// Limite de usos opcional: vazio = sem limite; 1–10000.
({int? valor, String? erro}) lerMaxUso(String texto) {
  final t = texto.trim();
  if (t.isEmpty) return (valor: null, erro: null);
  final n = int.tryParse(t);
  if (n == null || n < 1 || n > 10000) {
    return (valor: null, erro: 'O limite de usos vai de 1 a 10000.');
  }
  return (valor: n, erro: null);
}

String? validarEvento({required String nome, required String tag}) {
  if (nome.trim().isEmpty) return 'Informe o nome do evento.';
  if (formatarTagEvento(tag).isEmpty) {
    return 'A tag deve ter letras, números, hífen ou sublinhado.';
  }
  return null;
}

/// O arquivo começa com a assinatura `%PDF`? (Uma página de erro com status
/// 200 não pode ser salva como PDF.)
bool ehPdf(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x25 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x44 &&
    bytes[3] == 0x46;
