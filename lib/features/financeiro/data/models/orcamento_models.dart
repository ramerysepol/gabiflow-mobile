import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';

class LinhaOrcamento {
  const LinhaOrcamento({
    required this.rubricaId,
    required this.rubricaNome,
    required this.verbaId,
    required this.verbaNome,
    required this.planejado,
    required this.realizado,
  });

  final int rubricaId;
  final String rubricaNome;
  final int verbaId;
  final String verbaNome;
  final double planejado;
  final double realizado;

  factory LinhaOrcamento.fromJson(Map<String, dynamic> j) {
    final r = mapa(j['rubrica']);
    return LinhaOrcamento(
      rubricaId: inteiroOuNulo(r['id']) ?? 0,
      rubricaNome: textoOuNulo(r['nome']) ?? '',
      verbaId: inteiroOuNulo(r['verbaId']) ?? 0,
      verbaNome: textoOuNulo(r['verbaNome']) ?? '',
      planejado: numeroDe(j['planejado']),
      realizado: numeroDe(j['realizado']),
    );
  }
}

class Orcamento {
  const Orcamento({required this.ano, required this.linhas});
  final int ano;
  final List<LinhaOrcamento> linhas;

  factory Orcamento.fromJson(Map<String, dynamic> j) => Orcamento(
    ano: inteiroOuNulo(j['ano']) ?? DateTime.now().year,
    linhas: [
      for (final l in listaMapas(j['linhas'])) LinhaOrcamento.fromJson(l),
    ],
  );
}
