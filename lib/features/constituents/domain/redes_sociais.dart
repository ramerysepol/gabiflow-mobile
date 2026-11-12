/// Redes sociais da ficha (mesmas chaves e links da web).
library;

/// Ordem e rótulos. A chave do "outro" na web é `other`.
const redesSociais = <({String chave, String rotulo})>[
  (chave: 'facebook', rotulo: 'Facebook'),
  (chave: 'instagram', rotulo: 'Instagram'),
  (chave: 'twitter', rotulo: 'Twitter'),
  (chave: 'linkedin', rotulo: 'LinkedIn'),
  (chave: 'other', rotulo: 'Outro'),
];

/// Lê o JSON `redes_sociais` (objeto) mantendo só chaves com texto.
Map<String, String> lerRedesSociais(Object? bruto) {
  if (bruto is! Map) return const {};
  final r = <String, String>{};
  bruto.forEach((k, v) {
    final t = v?.toString().trim() ?? '';
    if (t.isNotEmpty) r[k.toString()] = t;
  });
  return r;
}

/// Link aberto ao tocar (como a web).
Uri? linkRedeSocial(String chave, String valor) {
  final v = valor.trim();
  if (v.isEmpty) return null;
  final pronto = switch (chave) {
    'facebook' => 'https://facebook.com/$v',
    'instagram' => 'https://instagram.com/${v.replaceFirst('@', '')}',
    'twitter' => 'https://twitter.com/${v.replaceFirst('@', '')}',
    'linkedin' => 'https://linkedin.com/in/$v',
    _ => v.startsWith('http') ? v : 'https://$v',
  };
  return Uri.tryParse(pronto);
}
