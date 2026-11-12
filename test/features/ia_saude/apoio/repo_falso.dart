import 'package:gabiflow_mobile/features/ia_saude/data/ia_saude_repositorio.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/alerta_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/saldo_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/situacao_ia.dart';

AlertaIa alertaTeste({
  String origem = 'bot',
  String provedor = 'openai',
  SituacaoIa situacao = SituacaoIa.semCreditos,
  DateTime? desde,
}) => AlertaIa(
  origem: origem,
  provedor: provedor,
  situacao: situacao,
  desde: desde ?? DateTime(2026, 11, 4),
  mensagem: 'Mensagem do servidor',
  modulosAfetados: const ['bot', 'resumo'],
);

/// Repositório simulado: sem rede.
class RepoFalso implements IaSaudeRepositorio {
  RepoFalso({
    this.saudeInicial = SaudeIa.vazia,
    this.saldosIniciais = const [],
    this.falhaSaude = false,
    this.falhaSaldos,
    this.falhaSalvar,
    this.falhaDiagnostico,
  });

  SaudeIa saudeInicial;
  List<ChaveSaldoIa> saldosIniciais;
  bool falhaSaude;
  IaSaudeErro? erroSaude;
  IaSaudeErro? falhaSaldos;
  IaSaudeErro? falhaSalvar;
  IaSaudeErro? falhaDiagnostico;
  int consultasSaude = 0;
  int diagnosticos = 0;
  final salvos = <Map<String, Object?>>[];

  @override
  Future<SaudeIa> saude() async {
    consultasSaude++;
    if (erroSaude != null) throw erroSaude!;
    if (falhaSaude) throw IaSaudeErro('falhou', status: 500);
    return saudeInicial;
  }

  @override
  Future<List<ChaveSaldoIa>> saldos() async {
    if (falhaSaldos != null) throw falhaSaldos!;
    return saldosIniciais;
  }

  @override
  Future<List<ChaveSaldoIa>> salvarSaldo({
    required String origem,
    required String provedor,
    required double? saldoUsd,
    double? limiteUsd,
  }) async {
    if (falhaSalvar != null) throw falhaSalvar!;
    salvos.add({
      'origem': origem,
      'provedor': provedor,
      'saldo': saldoUsd,
      'limite': limiteUsd,
    });
    return saldosIniciais;
  }

  @override
  Future<ResultadoDiagnostico> diagnosticar() async {
    diagnosticos++;
    if (falhaDiagnostico != null) throw falhaDiagnostico!;
    return const ResultadoDiagnostico(problemas: 1, total: 2);
  }
}
