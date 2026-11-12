/// Tipos de documento normativo aceitos pelo servidor (web: TIPOS).
class TipoRegimento {
  const TipoRegimento(this.id, this.rotulo, this.descricao);
  final String id;
  final String rotulo;
  final String descricao;
}

const tiposRegimento = [
  TipoRegimento(
    'regimento_interno',
    'Regimento Interno',
    'Rito, quórum e nomenclatura das votações',
  ),
  TipoRegimento(
    'lei_organica',
    'Lei Orgânica',
    'Base constitucional do município/estado',
  ),
  TipoRegimento(
    'resolucao',
    'Resolução',
    'Normas internas da casa legislativa',
  ),
  TipoRegimento('outros', 'Outros', 'Documentos normativos gerais'),
];

String rotuloTipoRegimento(String id) {
  for (final t in tiposRegimento) {
    if (t.id == id) return t.rotulo;
  }
  return id;
}

/// Limite do servidor em /api/ai/rag/upload.
const maxCaracteresRegimento = 500000;

class DocumentoRegimento {
  const DocumentoRegimento({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.descricao,
    required this.tamanhoChars,
    required this.numChunks,
    required this.criadoEm,
  });

  final int id;
  final String nome;
  final String tipo;
  final String? descricao;
  final int tamanhoChars;
  final int numChunks;
  final DateTime? criadoEm;

  /// A indexação é síncrona no servidor: o documento só aparece na lista
  /// depois de pronto. Sem trechos gerados, não serve para consulta.
  bool get indexado => numChunks > 0;

  factory DocumentoRegimento.fromJson(Map<String, dynamic> j) {
    int n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return DocumentoRegimento(
      id: n(j['id']),
      nome: '${j['nome'] ?? ''}',
      tipo: '${j['tipo'] ?? 'outros'}',
      descricao: (j['descricao'] as String?)?.trim().isEmpty ?? true
          ? null
          : j['descricao'] as String,
      tamanhoChars: n(j['tamanho_chars']),
      numChunks: n(j['num_chunks']),
      criadoEm: DateTime.tryParse('${j['created_at']}')?.toLocal(),
    );
  }
}

/// Erro de validação do formulário de envio; nulo se estiver ok.
String? validarEnvioRegimento({required String nome, required String texto}) {
  if (nome.trim().isEmpty) return 'Informe o nome do documento.';
  if (texto.trim().isEmpty) return 'Cole o texto ou escolha um arquivo .txt.';
  if (texto.length > maxCaracteresRegimento) {
    return 'Documento muito grande (máximo $maxCaracteresRegimento caracteres).';
  }
  return null;
}
