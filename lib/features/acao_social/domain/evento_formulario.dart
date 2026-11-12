// Regras puras do formulario de evento (mesmas do EventCreator/EventList do
// painel e de POST/PUT /api/expresso-saude/events).

/// Tag do evento: minusculas, sem acento, so letras/numeros/hifen
/// (mesma normalizacao do `slugify` do EventCreator).
String slugTagEvento(String texto) {
  const de = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const para = 'aaaaaaceeeeiiiinooooouuuuyy';
  final sb = StringBuffer();
  for (final c in texto.toLowerCase().split('')) {
    final i = de.indexOf(c);
    sb.write(i >= 0 ? para[i] : c);
  }
  return sb
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

class EventoFormulario {
  const EventoFormulario({
    this.nome = '',
    this.tag = '',
    this.descricao = '',
    this.dataEvento,
    this.local = '',
    this.validadeDias,
    this.maxUso,
    this.vagas = const {},
    this.templateMeta,
    this.templateIdioma,
  });

  final String nome;
  final String tag;
  final String descricao;
  final DateTime? dataEvento;
  final String local;

  /// Criacao: padrao 7, 0 = sem limite de tempo. Edicao: nulo = nao alterar.
  final int? validadeDias;

  /// Nulo ou 0 = sem limite.
  final int? maxUso;

  /// slug da especialidade -> total de vagas.
  final Map<String, int> vagas;
  final String? templateMeta;
  final String? templateIdioma;

  static String dataParaApi(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Mensagem de erro ou nulo quando valido.
  String? validar({required bool criacao}) {
    if (nome.trim().isEmpty) return 'Informe o nome do evento.';
    if (criacao) {
      if (slugTagEvento(tag).isEmpty) return 'Informe a tag do evento.';
      if (!vagas.values.any((v) => v > 0)) {
        return 'Informe vagas em ao menos uma especialidade.';
      }
    }
    return null;
  }

  /// Corpo do POST /events.
  Map<String, dynamic> paraCriacao() => {
    'nome': nome.trim(),
    'tag': slugTagEvento(tag),
    if (descricao.trim().isNotEmpty) 'descricao': descricao.trim(),
    if (dataEvento != null) 'data_evento': dataParaApi(dataEvento!),
    if (local.trim().isNotEmpty) 'local_evento': local.trim(),
    'validade_dias': validadeDias ?? 7,
    if ((maxUso ?? 0) > 0) 'max_uso': maxUso,
    'especialidades': [
      for (final e in vagas.entries.where((e) => e.value > 0))
        {'slug': e.key, 'total_vagas': e.value},
    ],
    'template_meta_name': templateMeta,
    'template_meta_language': templateMeta == null
        ? null
        : (templateIdioma ?? 'pt_BR'),
  };

  /// Corpo do PUT /events/{id}. Como o painel: validade so se informada;
  /// limite vazio = 0 (ilimitado); template nulo remove o vinculo.
  Map<String, dynamic> paraEdicao() => {
    'nome': nome.trim(),
    'descricao': descricao.trim().isEmpty ? null : descricao.trim(),
    // So' envia a data se foi alterada (evita deslocar o dia por fuso).
    if (dataEvento != null) 'data_evento': dataParaApi(dataEvento!),
    'local_evento': local.trim().isEmpty ? null : local.trim(),
    'especialidades': [
      for (final e in vagas.entries) {'slug': e.key, 'total_vagas': e.value},
    ],
    'template_meta_name': templateMeta,
    'template_meta_language': templateMeta == null
        ? null
        : (templateIdioma ?? 'pt_BR'),
    if (validadeDias != null && validadeDias! > 0)
      'validade_dias': validadeDias,
    'max_uso': maxUso ?? 0,
  };
}
