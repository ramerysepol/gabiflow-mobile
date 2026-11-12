/// Itens ligados ao munícipe: documentos e emendas que pediu.
library;

class DocumentoMunicipe {
  const DocumentoMunicipe({
    required this.id,
    required this.titulo,
    required this.tipo,
    this.status,
    this.numero,
    this.criadoEm,
  });

  final String id;
  final String titulo;
  final String tipo;
  final String? status;
  final String? numero;
  final String? criadoEm;

  factory DocumentoMunicipe.fromJson(Map<String, dynamic> j) =>
      DocumentoMunicipe(
        id: j['id']?.toString() ?? '',
        titulo: (j['titulo'] ?? j['title'] ?? 'Sem título').toString(),
        tipo: (j['tipo'] ?? j['type'] ?? '').toString(),
        status: j['status']?.toString(),
        numero: j['numero_documento']?.toString(),
        criadoEm: (j['created_at'] ?? j['createdAt'])?.toString(),
      );
}

class EmendaMunicipe {
  const EmendaMunicipe({
    required this.id,
    required this.objeto,
    required this.valor,
    this.status,
    this.beneficiario,
    this.municipio,
    this.bairro,
    this.emendaTitulo,
    this.atualizadaEm,
  });

  final String id;
  final String objeto;
  final double valor;
  final String? status;
  final String? beneficiario;
  final String? municipio;
  final String? bairro;
  final String? emendaTitulo;
  final String? atualizadaEm;

  factory EmendaMunicipe.fromJson(Map<String, dynamic> j) {
    String? aninhado(Object? o, String chave) =>
        o is Map ? o[chave]?.toString() : null;
    final v = j['valor'];
    return EmendaMunicipe(
      id: j['id']?.toString() ?? '',
      objeto: (j['objeto'] ?? 'Sem descrição').toString(),
      valor: v is num ? v.toDouble() : double.tryParse('$v') ?? 0,
      status: j['status']?.toString(),
      beneficiario: aninhado(j['beneficiario'], 'nome'),
      municipio: aninhado(j['municipio'], 'nome'),
      bairro: j['bairro']?.toString(),
      emendaTitulo: aninhado(j['emenda'], 'titulo'),
      atualizadaEm: j['updatedAt']?.toString(),
    );
  }
}

class EmendasDoMunicipe {
  const EmendasDoMunicipe({required this.itens, required this.total});
  final List<EmendaMunicipe> itens;
  final int total;
}
