class FiltrosModel {
  final List<int> anos;
  final List<String> ufs;
  final List<String> cargos;
  final List<String> partidos;
  final List<SituacaoOpcao> situacoes;

  const FiltrosModel({
    required this.anos,
    required this.ufs,
    required this.cargos,
    this.partidos = const [],
    this.situacoes = const [],
  });

  factory FiltrosModel.fromJson(Map<String, dynamic> json) {
    return FiltrosModel(
      anos: List<int>.from(
        (json['anos'] as List? ?? []).map(
          (e) => e is int ? e : int.tryParse(e.toString()) ?? 0,
        ),
      ),
      ufs: List<String>.from(json['ufs'] as List? ?? []),
      cargos: List<String>.from(json['cargos'] as List? ?? []),
      partidos: List<String>.from(json['partidos'] as List? ?? []),
      situacoes: (json['situacoes'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => SituacaoOpcao(
              valor: e['valor']?.toString() ?? '',
              nome: e['nome']?.toString() ?? '',
            ),
          )
          .toList(),
    );
  }

  factory FiltrosModel.empty() =>
      const FiltrosModel(anos: [], ufs: [], cargos: []);
}

class SituacaoOpcao {
  final String valor;
  final String nome;
  const SituacaoOpcao({required this.valor, required this.nome});
}
