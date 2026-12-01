import '../../../documentos/domain/texto_legivel.dart';

/// Documento listado em GET /api/mobile/documents.
class DocumentoResumo {
  final int id;
  final String tipo;
  final String titulo;
  final String? numero;
  final String? status;
  final DateTime? criadoEm;

  const DocumentoResumo({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.numero,
    this.status,
    this.criadoEm,
  });

  factory DocumentoResumo.fromJson(Map<String, dynamic> j) => DocumentoResumo(
    id: int.tryParse('${j['id']}') ?? 0,
    tipo: '${j['tipo'] ?? 'documento'}',
    titulo: '${j['titulo'] ?? 'Sem título'}',
    numero: _s(j['numero_documento']),
    status: _s(j['status']),
    criadoEm: DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal(),
  );
}

String? _s(dynamic v) {
  final s = v?.toString() ?? '';
  return s.isEmpty ? null : s;
}

/// Resposta de POST /api/mobile/documents/gerar.
class DocumentoGerado {
  final String conteudo;

  /// Texto puro, sem tags: é o que o app mostra e edita. Servidor antigo não
  /// manda `texto`; nesse caso vem de `conteudo` limpo no app.
  final String texto;
  final String html;
  final String pedido;
  final String destinatarioNome;
  final String destinatarioInstituicao;
  final String tituloSugerido;
  final String tipo;
  final String numero;

  const DocumentoGerado({
    required this.conteudo,
    required this.texto,
    required this.html,
    this.pedido = '',
    this.destinatarioNome = '',
    this.destinatarioInstituicao = '',
    required this.tituloSugerido,
    required this.tipo,
    required this.numero,
  });

  factory DocumentoGerado.fromJson(Map<String, dynamic> j) {
    final conteudo = '${j['conteudo'] ?? ''}';
    final texto = j['texto'] is String ? j['texto'] as String : null;
    final dest = j['destinatario'] is Map
        ? Map<String, dynamic>.from(j['destinatario'] as Map)
        : const <String, dynamic>{};
    return DocumentoGerado(
      conteudo: conteudo,
      texto: texto ?? textoLegivel(conteudo),
      html: '${j['html'] ?? ''}',
      pedido: _s(j['pedido']) ?? '',
      destinatarioNome: _s(dest['nome']) ?? '',
      destinatarioInstituicao: _s(dest['instituicao']) ?? '',
      tituloSugerido: '${j['titulo_sugerido'] ?? ''}',
      tipo: '${j['tipo'] ?? 'oficio'}',
      numero: '${j['numero_documento'] ?? ''}',
    );
  }
}

/// Documento salvo (POST /api/mobile/documents). O servidor devolve id e,
/// conforme a versão, `numero_documento`; na falta dele vale o gerado.
class DocumentoSalvo {
  final int id;
  final String? numero;
  const DocumentoSalvo({required this.id, this.numero});

  factory DocumentoSalvo.fromJson(Map<String, dynamic> j) => DocumentoSalvo(
    id: int.tryParse('${j['id']}') ?? 0,
    numero: _s(j['numero_documento']),
  );
}
