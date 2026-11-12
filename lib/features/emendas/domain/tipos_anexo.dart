// Tipos de anexo aceitos pelo servidor (MIMES_PERMITIDOS de lib/demandas/
// anexos.ts, limite de 25 MB). Fora disso o servidor responde 400 "Tipo de
// arquivo não permitido": o seletor só oferece estas extensões e o MIME é
// sempre explícito (sem isso o Dio manda octet-stream e o servidor recusa).

/// 25 MB (LIMITE_BYTES do servidor).
const limiteAnexoBytes = 25 * 1024 * 1024;

/// Texto do limite para telas.
const textoLimiteAnexo = '25 MB';

const _mimePorExtensao = <String, String>{
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'heic': 'image/heic',
  'heif': 'image/heif',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ppt': 'application/vnd.ms-powerpoint',
  'pptx':
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'odt': 'application/vnd.oasis.opendocument.text',
  'ods': 'application/vnd.oasis.opendocument.spreadsheet',
  'txt': 'text/plain',
  'html': 'text/html',
  'htm': 'text/html',
};

/// Extensões oferecidas no seletor de arquivos.
List<String> get extensoesAnexo => _mimePorExtensao.keys.toList();

String _extensao(String nome) =>
    nome.contains('.') ? nome.split('.').last.toLowerCase() : '';

/// MIME aceito pelo servidor para o nome do arquivo, ou nulo se o tipo não é
/// aceito (xml, csv, zip... seriam recusados).
String? mimeAnexoDe(String nome) => _mimePorExtensao[_extensao(nome)];

/// Mensagem de erro se o arquivo não pode ser enviado; nulo se está ok.
String? validarAnexo(String nome, int tamanhoBytes) {
  if (mimeAnexoDe(nome) == null) {
    return 'Tipo de arquivo não aceito. Use PDF, imagem, Word, Excel, '
        'PowerPoint ou texto.';
  }
  if (tamanhoBytes > limiteAnexoBytes) {
    return 'Arquivo acima de $textoLimiteAnexo.';
  }
  return null;
}
