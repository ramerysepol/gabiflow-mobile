import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';

/// Total de uma rubrica dentro da prestacao (com o teto, se houver).
class TotalRubricaPrestacao {
  const TotalRubricaPrestacao({
    required this.rubricaId,
    required this.nome,
    required this.valor,
    this.teto,
  });

  final int rubricaId;
  final String nome;
  final double valor;
  final double? teto;

  factory TotalRubricaPrestacao.fromJson(Map<String, dynamic> j) =>
      TotalRubricaPrestacao(
        rubricaId: inteiroOuNulo(j['rubricaId']) ?? 0,
        nome: textoOuNulo(j['nome']) ?? '',
        valor: numeroDe(j['valor']),
        teto: numeroOuNulo(j['teto']),
      );
}

/// Prestacao de contas de uma verba em um mes (`GET prestacoes`).
class Prestacao {
  const Prestacao({
    required this.id,
    required this.verbaId,
    required this.verbaNome,
    required this.competencia,
    required this.status,
    required this.despesas,
    required this.receitas,
    required this.porRubrica,
    required this.qtdLancamentos,
    required this.qtdSemComprovante,
    this.fechadoPorNome,
    this.fechadoEm,
    this.observacoes,
    this.temPdf = false,
  });

  final int id;
  final int verbaId;
  final String verbaNome;
  final String competencia; // YYYY-MM-DD
  final String status; // aberta | fechada | enviada
  final double despesas;
  final double receitas;
  final List<TotalRubricaPrestacao> porRubrica;
  final int qtdLancamentos;
  final int qtdSemComprovante;
  final String? fechadoPorNome;
  final String? fechadoEm;
  final String? observacoes;

  /// `urlPdf` nulo = PDF indisponivel (a rota devolve 404 PDF_INDISPONIVEL).
  final bool temPdf;

  String get competenciaMes =>
      competencia.length >= 7 ? competencia.substring(0, 7) : competencia;

  bool get fechada => status != 'aberta';

  factory Prestacao.fromJson(Map<String, dynamic> j) {
    final verba = mapa(j['verba']);
    final totais = mapa(j['totais']);
    final fechadoPor = j['fechadoPor'] is Map ? mapa(j['fechadoPor']) : null;
    return Prestacao(
      id: inteiroOuNulo(j['id']) ?? 0,
      verbaId: inteiroOuNulo(verba['id']) ?? 0,
      verbaNome: textoOuNulo(verba['nome']) ?? '',
      competencia: textoOuNulo(j['competencia']) ?? '',
      status: textoOuNulo(j['status']) ?? 'aberta',
      despesas: numeroDe(totais['despesas']),
      receitas: numeroDe(totais['receitas']),
      porRubrica: [
        for (final r in listaMapas(totais['porRubrica']))
          TotalRubricaPrestacao.fromJson(r),
      ],
      qtdLancamentos: inteiroOuNulo(j['qtdLancamentos']) ?? 0,
      qtdSemComprovante: inteiroOuNulo(j['qtdSemComprovante']) ?? 0,
      fechadoPorNome: textoOuNulo(fechadoPor?['nome']),
      fechadoEm: textoOuNulo(j['fechadoEm']),
      observacoes: textoOuNulo(j['observacoes']),
      temPdf: textoOuNulo(j['urlPdf']) != null,
    );
  }
}
