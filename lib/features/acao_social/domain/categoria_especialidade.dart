// Categoria do catalogo de especialidades: campo livre normalizado para
// token (mesma regra de slugify do painel e das rotas /especialidades).

const sugestoesCategoria = <(String, String)>[
  ('medico', 'Médico'),
  ('exame', 'Exame'),
  ('odonto', 'Odontologia'),
  ('saude', 'Saúde'),
  ('juridico', 'Jurídico'),
  ('beleza', 'Beleza'),
  ('assistencia-social', 'Assistência Social'),
  ('educacao', 'Educação'),
  ('outros', 'Outros'),
];

String tokenCategoria(String texto) {
  const de = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const para = 'aaaaaaceeeeiiiinooooouuuuyy';
  final sb = StringBuffer();
  for (final c in texto.trim().toLowerCase().split('')) {
    final i = de.indexOf(c);
    sb.write(i >= 0 ? para[i] : c);
  }
  final t = sb
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return t.isEmpty ? 'outros' : t;
}

/// Rotulo amigavel: preset conhecido ou o token capitalizado.
String rotuloCategoria(String token) {
  for (final s in sugestoesCategoria) {
    if (s.$1 == token) return s.$2;
  }
  if (token.isEmpty) return 'Outros';
  final texto = token.replaceAll('-', ' ');
  return texto[0].toUpperCase() + texto.substring(1);
}
