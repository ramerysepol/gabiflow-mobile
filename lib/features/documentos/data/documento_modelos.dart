// Modelos do módulo Documentos (lista geral e detalhe). Os de geração/gravação
// (DocumentoGerado, DocumentoSalvo) vêm de features/demands.

import '../../../core/formatacao/data_hora.dart';
import '../domain/texto_legivel.dart';

String? _s(dynamic v) {
  final s = v?.toString() ?? '';
  return s.isEmpty ? null : s;
}

int? _i(dynamic v) {
  final n = int.tryParse('${v ?? ''}');
  return (n == null || n <= 0) ? null : n;
}

/// Linha da lista. Aceita o formato de /api/mobile/documents (pt) e o de
/// /api/documents (title/type), usado quando há busca.
class DocumentoLinha {
  const DocumentoLinha({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.status,
    this.numero,
    this.demandaId,
    this.demandaTitulo,
    this.eleitorId,
    this.criadoEm,
  });

  final int id;
  final String tipo, titulo;
  final String? status, numero, demandaTitulo;
  final int? demandaId, eleitorId;
  final DateTime? criadoEm;

  factory DocumentoLinha.fromJson(Map<String, dynamic> j) => DocumentoLinha(
    id: int.tryParse('${j['id']}') ?? 0,
    tipo: _s(j['tipo'] ?? j['type']) ?? 'documento',
    titulo: _s(j['titulo'] ?? j['title']) ?? 'Sem título',
    status: _s(j['status']),
    numero: _s(j['numero_documento']),
    demandaId: _i(j['demanda_id']),
    demandaTitulo: _s(j['demanda_titulo']),
    eleitorId: _i(j['eleitor_id']),
    criadoEm: lerData(j['created_at'])?.toLocal(),
  );
}

class PaginaDocumentos {
  const PaginaDocumentos(this.itens, {required this.temMais});
  final List<DocumentoLinha> itens;
  final bool temMais;
}

/// Detalhe de GET /api/documents/:id.
class DocumentoDetalhe {
  const DocumentoDetalhe({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.conteudo,
    required this.texto,
    this.status,
    this.eleitorId,
    this.demandaId,
    this.numero,
    this.criadoEm,
    this.atualizadoEm,
  });

  final int id;
  final String tipo, titulo, conteudo;

  /// Texto puro (sem tags): o que o app mostra e edita.
  final String texto;
  final String? status, numero;
  final int? eleitorId, demandaId;
  final DateTime? criadoEm, atualizadoEm;

  factory DocumentoDetalhe.fromJson(Map<String, dynamic> j) {
    final conteudo = '${j['conteudo'] ?? ''}';
    return DocumentoDetalhe(
      id: int.tryParse('${j['id']}') ?? 0,
      tipo: _s(j['tipo']) ?? 'documento',
      titulo: _s(j['titulo']) ?? 'Sem título',
      conteudo: conteudo,
      texto: j['texto'] is String
          ? j['texto'] as String
          : textoLegivel(conteudo),
      status: _s(j['status']),
      eleitorId: _i(j['eleitor_id']),
      demandaId: _i(j['demanda_id']),
      numero: _s(j['numero_documento']),
      criadoEm: lerData(j['created_at'])?.toLocal(),
      atualizadoEm: lerData(j['updated_at'])?.toLocal(),
    );
  }
}
