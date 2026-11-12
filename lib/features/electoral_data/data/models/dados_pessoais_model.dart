class DadosPessoaisModel {
  final int? idade;
  final String? genero;
  final String? instrucao;
  final String? estadoCivil;
  final String? racaCor;
  final String? nascimento; // YYYY-MM-DD
  final String? ocupacao;

  const DadosPessoaisModel({
    this.idade,
    this.genero,
    this.instrucao,
    this.estadoCivil,
    this.racaCor,
    this.nascimento,
    this.ocupacao,
  });

  static String? _texto(dynamic v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  factory DadosPessoaisModel.fromJson(Map<String, dynamic> json) {
    final idade = json['idade'];
    return DadosPessoaisModel(
      idade: idade is num ? idade.toInt() : int.tryParse('${idade ?? ''}'),
      genero: _texto(json['genero']),
      instrucao: _texto(json['instrucao']),
      estadoCivil: _texto(json['estado_civil']),
      racaCor: _texto(json['raca_cor']),
      nascimento: _texto(json['nascimento']),
      ocupacao: _texto(json['ocupacao']),
    );
  }
}
