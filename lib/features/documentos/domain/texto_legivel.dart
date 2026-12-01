// Texto legível de um documento: o que o usuário lê e edita. Função pura.
//
// O servidor novo já manda `texto` pronto; este é o plano B para servidor
// antigo, que devolve `conteudo` com HTML, cerca de código (```html) ou tags
// escapadas (&lt;p&gt;). Nunca mostramos HTML cru.

final _cercaAbre = RegExp(r'^\s*```[a-zA-Z0-9_-]*[ \t]*\r?\n?');
final _cercaFecha = RegExp(r'\r?\n?[ \t]*```\s*$');
final _blocosIgnorados = RegExp(
  r'<(style|script|head|title)\b[^>]*>[\s\S]*?</\1\s*>',
  caseSensitive: false,
);
final _comentarios = RegExp(r'<!--[\s\S]*?-->');
final _fechaParagrafo = RegExp(
  r'</(p|div|h[1-6]|blockquote|section|article|table)\s*>',
  caseSensitive: false,
);
final _fechaLinha = RegExp(r'</(li|tr)\s*>|<br\s*/?>', caseSensitive: false);
final _abreItem = RegExp(r'<li\b[^>]*>', caseSensitive: false);
final _qualquerTag = RegExp(r'</?[a-zA-Z][^>]*>');
final _entidadeEscapada = RegExp(
  r'&lt;\s*/?\s*[a-zA-Z][^&]*?&gt;',
  caseSensitive: false,
);

String _semCercas(String t) =>
    t.replaceFirst(_cercaAbre, '').replaceFirst(_cercaFecha, '');

String _decodificar(String t) {
  var s = t
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final n = int.tryParse(m.group(1)!);
    return n == null ? m.group(0)! : String.fromCharCode(n);
  });
  s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
    final n = int.tryParse(m.group(1)!, radix: 16);
    return n == null ? m.group(0)! : String.fromCharCode(n);
  });
  return s.replaceAll('&amp;', '&');
}

/// Converte `conteudo` (texto, HTML, HTML escapado, com ou sem cerca de código)
/// em texto puro: parágrafos separados por linha em branco, itens de lista
/// como "- ", sem tags e com as entidades decodificadas.
String textoLegivel(String? conteudo) {
  if (conteudo == null || conteudo.trim().isEmpty) return '';
  var t = _semCercas(conteudo.replaceAll('\r\n', '\n'));

  // Tags escapadas (&lt;p&gt;) viram tags de verdade antes de limpar.
  if (_entidadeEscapada.hasMatch(t)) {
    t = t.replaceAllMapped(
      _entidadeEscapada,
      (m) => m.group(0)!.replaceAll('&lt;', '<').replaceAll('&gt;', '>'),
    );
  }

  t = t
      .replaceAll(_comentarios, '')
      .replaceAll(_blocosIgnorados, '')
      .replaceAll(_abreItem, '- ')
      .replaceAll(_fechaParagrafo, '\n\n')
      .replaceAll(_fechaLinha, '\n')
      .replaceAll(_qualquerTag, '');
  t = _decodificar(t);

  final linhas = t.split('\n').map((l) => l.replaceAll(RegExp(r'[ \t]+$'), ''));
  return linhas.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}
