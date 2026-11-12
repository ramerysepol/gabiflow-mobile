// Mensagens específicas para arquivo recusado pelo servidor (Finanças e
// Emendas): 400 VALIDATION com details{campo:'arquivo',motivo,...} e 413
// TOO_LARGE. Lógica pura.

/// Mensagem em português ou null se o erro não for de recusa de arquivo.
String? mensagemRecusaArquivo(
  String? codigo,
  Map<String, dynamic> details, {
  int? status,
}) {
  final motivo = details['motivo']?.toString();
  final ehArquivo = details['campo'] == 'arquivo';
  if (codigo == 'TOO_LARGE' || status == 413 || motivo == 'TAMANHO_EXCEDIDO') {
    return 'Arquivo acima de ${_limiteMb(details['limiteBytes'])}';
  }
  if (!ehArquivo) return null;
  switch (motivo) {
    case 'TIPO_NAO_PERMITIDO':
      final mime = details['mime']?.toString();
      return mime == null || mime.isEmpty
          ? 'Tipo de arquivo não aceito'
          : 'Tipo de arquivo não aceito ($mime)';
    case 'ARQUIVO_VAZIO':
      return 'Arquivo vazio';
  }
  return null;
}

String _limiteMb(Object? bytes) {
  final b = bytes is num ? bytes : num.tryParse('$bytes');
  final mb = (b == null || b <= 0) ? 25 : (b / (1024 * 1024)).round();
  return '$mb MB';
}
