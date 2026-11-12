/// Campos de texto opcionais do evento e como entram no corpo do POST/PUT.
///
/// Regra da API: chave ausente = nao mexe; string vazia = nao mexe;
/// `null` = limpa. Por isso, na edicao, `null` so' vai quando o campo tinha
/// valor e a pessoa o esvaziou; campo inalterado e' omitido.
library;

const chavesCamposOpcionais = [
  'descricao',
  'location',
  'url_evento',
  'notas_internas',
  'cor',
];

/// [atuais] e [originais] usam as chaves de [chavesCamposOpcionais].
/// [originais] e' ignorado na criacao.
Map<String, String?> corpoCamposOpcionais({
  required bool edicao,
  required Map<String, String?> atuais,
  Map<String, String?> originais = const {},
}) {
  final corpo = <String, String?>{};
  for (final chave in chavesCamposOpcionais) {
    final atual = (atuais[chave] ?? '').trim();
    final original = (originais[chave] ?? '').trim();
    if (!edicao) {
      if (atual.isNotEmpty) corpo[chave] = atual;
    } else if (atual.isEmpty) {
      if (original.isNotEmpty) corpo[chave] = null;
    } else if (atual != original) {
      corpo[chave] = atual;
    }
  }
  return corpo;
}
