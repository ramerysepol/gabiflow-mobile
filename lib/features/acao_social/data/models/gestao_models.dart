// Models da gestao do modulo Acao Social (configuracoes do painel).

String? _s(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

int? _i(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

/// Especialidade do CATALOGO do tenant (/api/expresso-saude/especialidades).
class EspecialidadeCatalogo {
  const EspecialidadeCatalogo({
    required this.id,
    required this.nome,
    required this.slug,
    required this.categoria,
    required this.ativo,
    required this.ordem,
  });

  final String id;
  final String nome;
  final String slug;
  final String categoria;
  final bool ativo;
  final int ordem;

  factory EspecialidadeCatalogo.fromJson(Map<String, dynamic> j) =>
      EspecialidadeCatalogo(
        id: j['id']?.toString() ?? '',
        nome: j['nome']?.toString() ?? '',
        slug: j['slug']?.toString() ?? '',
        categoria: _s(j['categoria']) ?? 'outros',
        ativo: j['ativo'] != false,
        ordem: _i(j['ordem']) ?? 0,
      );
}

/// Dados do QR Code/link do evento (GET /events/{id}).
class EventoQrConfig {
  const EventoQrConfig({
    this.registrationUrl,
    this.expiraEm,
    this.maxUso,
    this.usos,
    this.ativo = true,
    this.templateMeta,
  });

  final String? registrationUrl;
  final DateTime? expiraEm;
  final int? maxUso;
  final int? usos;
  final bool ativo;
  final String? templateMeta;

  bool get expirado => expiraEm != null && expiraEm!.isBefore(DateTime.now());

  factory EventoQrConfig.fromJson(Map<String, dynamic> j) => EventoQrConfig(
    registrationUrl: _s(j['registration_url']),
    expiraEm: DateTime.tryParse(_s(j['qrcode_expires_at']) ?? '')?.toLocal(),
    maxUso: _i(j['qrcode_max_usage']),
    usos: _i(j['qrcode_usage_count']),
    ativo: j['qrcode_ativo'] != false,
    templateMeta: _s(j['template_meta_name']),
  );
}

/// Template Meta aprovado (UTILITY, ate 1 variavel) para o pos-cadastro.
class TemplateMeta {
  const TemplateMeta(this.nome, this.idioma);
  final String nome;
  final String idioma;

  /// Mesmo filtro do painel: APPROVED + UTILITY + no maximo 1 variavel {{n}}.
  static List<TemplateMeta> deRespostaJson(dynamic templates) {
    if (templates is! List) return const [];
    final out = <TemplateMeta>[];
    for (final t in templates.whereType<Map<String, dynamic>>()) {
      if (t['status'] != 'APPROVED') continue;
      if ((t['category']?.toString() ?? '').toUpperCase() != 'UTILITY') {
        continue;
      }
      var texto = '';
      final comps = t['components'];
      if (comps is List) {
        for (final c in comps.whereType<Map<String, dynamic>>()) {
          if ((c['type']?.toString() ?? '').toUpperCase() == 'BODY') {
            texto = c['text']?.toString() ?? '';
            break;
          }
        }
      }
      if (RegExp(r'\{\{\s*\d+\s*\}\}').allMatches(texto).length > 1) {
        continue;
      }
      final nome = t['name']?.toString();
      if (nome == null || nome.isEmpty) continue;
      out.add(TemplateMeta(nome, t['language']?.toString() ?? 'pt_BR'));
    }
    return out;
  }
}
