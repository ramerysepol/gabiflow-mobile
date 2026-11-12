/// Linha de `municipios[]` de GET /comparar: votos de todos os candidatos
/// (ordem de `candidatos[]`), vencedor e vantagem do líder.
class MunicipioComparadoModel {
  final String idMunicipio;
  final String nome;
  final List<int> votos;
  final int total;
  final int? vencedorIdx;
  final bool empate;
  final String rotuloVencedor;
  final int diferencaLider;

  const MunicipioComparadoModel({
    required this.idMunicipio,
    required this.nome,
    required this.votos,
    required this.total,
    required this.vencedorIdx,
    required this.empate,
    required this.rotuloVencedor,
    required this.diferencaLider,
  });

  factory MunicipioComparadoModel.fromJson(Map<String, dynamic> json) {
    final votos = [for (final v in (json['votos'] as List? ?? [])) toInt(v)];
    return MunicipioComparadoModel(
      idMunicipio: json['id_municipio']?.toString() ?? '',
      nome: json['nome'] as String? ?? '',
      votos: votos,
      total: json['total'] != null
          ? toInt(json['total'])
          : votos.fold<int>(0, (a, b) => a + b),
      vencedorIdx: json['vencedor_idx'] == null
          ? null
          : toInt(json['vencedor_idx']),
      empate: json['empate'] == true,
      rotuloVencedor: json['rotulo_vencedor'] as String? ?? '',
      diferencaLider: toInt(json['diferenca_lider']),
    );
  }

  static int toInt(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }
}
