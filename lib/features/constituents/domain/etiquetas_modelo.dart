/// Modelos de etiqueta de endereçamento (GET /api/label-templates).
library;

class ModeloEtiqueta {
  const ModeloEtiqueta({
    required this.id,
    required this.nome,
    required this.ativo,
    this.colunas,
    this.linhas,
    this.larguraMm,
    this.alturaMm,
  });

  final String id;
  final String nome;
  final bool ativo;
  final int? colunas;
  final int? linhas;
  final double? larguraMm;
  final double? alturaMm;

  /// Etiquetas por folha, quando o modelo informa colunas e linhas.
  int? get porFolha =>
      (colunas != null && linhas != null) ? colunas! * linhas! : null;

  String get detalhe {
    final partes = <String>[];
    if (larguraMm != null && alturaMm != null) {
      partes.add('${_mm(larguraMm!)} x ${_mm(alturaMm!)} mm');
    }
    if (porFolha != null) partes.add('$porFolha por folha');
    return partes.join(' · ');
  }

  static String _mm(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  static ModeloEtiqueta? deJson(Map<String, dynamic> j) {
    final id = j['id']?.toString();
    if (id == null || id.isEmpty) return null;
    int? i(Object? v) => int.tryParse(v?.toString() ?? '');
    double? d(Object? v) => double.tryParse(v?.toString() ?? '');
    final ativo = j['active'];
    return ModeloEtiqueta(
      id: id,
      nome: j['name']?.toString() ?? 'Modelo $id',
      ativo: ativo == null || ativo == true || ativo == 'true' || ativo == 1,
      colunas: i(j['columns']),
      linhas: i(j['rows']),
      larguraMm: d(j['label_width_mm']),
      alturaMm: d(j['label_height_mm']),
    );
  }
}

/// Só os modelos ativos (a API devolve os inativos junto).
List<ModeloEtiqueta> modelosAtivos(Object? bruto) {
  if (bruto is! List) return const [];
  return bruto
      .whereType<Map<String, dynamic>>()
      .map(ModeloEtiqueta.deJson)
      .whereType<ModeloEtiqueta>()
      .where((m) => m.ativo)
      .toList();
}

/// Máximo de munícipes por geração de etiquetas pelo app.
const maximoEtiquetas = 3000;

/// Corpo do POST /api/constituents/labels/pdf (ids numéricos, na ordem).
Map<String, dynamic> corpoEtiquetas(List<int> ids, String modeloId) => {
  'constituentIds': ids,
  'template': modeloId,
};
