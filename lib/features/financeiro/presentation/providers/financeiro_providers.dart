import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/financeiro_datasource.dart';
import '../../data/datasources/lancamentos_datasource.dart';
import '../../data/models/cadastro_models.dart';
import '../../data/models/lancamento_models.dart';
import '../../data/models/saldo_models.dart';
import '../../../emendas/presentation/providers/destinacao_detalhe_provider.dart';
import '../../domain/filtros_lancamentos.dart';
import 'financeiro_gestao_providers.dart';

final financeiroDataSourceProvider = Provider<FinanceiroDataSource>(
  (ref) => FinanceiroDataSource(ref.watch(apiClientProvider)),
);

final lancamentosDataSourceProvider = Provider<LancamentosDataSource>(
  (ref) => LancamentosDataSource(ref.watch(apiClientProvider)),
);

/// Saldo do mes (verbas, alertas, proximos vencimentos).
final saldoProvider = FutureProvider.autoDispose.family<SaldoResposta, String>(
  (ref, competencia) =>
      ref.watch(financeiroDataSourceProvider).saldo(competencia),
);

/// Evolucao de 12 meses ate a competencia.
final evolucaoProvider = FutureProvider.autoDispose
    .family<List<EvolucaoMes>, String>(
      (ref, competencia) =>
          ref.watch(financeiroDataSourceProvider).evolucao(competencia),
    );

final verbasProvider = FutureProvider.autoDispose<List<VerbaCadastro>>(
  (ref) => ref.watch(financeiroDataSourceProvider).verbas(),
);

final contasProvider = FutureProvider.autoDispose<List<ContaFinanceira>>(
  (ref) => ref.watch(financeiroDataSourceProvider).contas(),
);

/// Lista paginada com os filtros como chave.
final lancamentosListaProvider = FutureProvider.autoDispose
    .family<ResultadoLancamentos, FiltrosLancamentos>(
      (ref, filtros) =>
          ref.watch(lancamentosDataSourceProvider).listar(filtros),
    );

final lancamentoProvider = FutureProvider.autoDispose
    .family<LancamentoDetalhe, int>(
      (ref, id) => ref.watch(lancamentosDataSourceProvider).obter(id),
    );

/// Recarrega tudo que depende de lançamentos depois de uma escrita: painel
/// (saldo e evolução), listas, detalhes, prestações, orçamento (coluna
/// "realizado"), fornecedores (total de 12 meses) e o detalhe da destinação
/// de emenda (lançamentos vinculados).
void financeiroAtualizado(WidgetRef ref, {int? lancamentoId}) =>
    invalidarFinanceiro(ref.invalidate);

/// Igual a [financeiroAtualizado], para quando só há o container.
void financeiroAtualizadoNoContainer(ProviderContainer c) =>
    invalidarFinanceiro(c.invalidate);

/// Nova atualização depois de alguns segundos: usada quando o servidor
/// continua trabalhando numa operação longa (502/504/524). Sobrevive ao
/// fechamento da tela que a pediu.
void financeiroAtualizadoDepois(
  BuildContext context, {
  Duration atraso = const Duration(seconds: 8),
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  Timer(atraso, () => financeiroAtualizadoNoContainer(container));
}

/// Núcleo (testável): invalida cada provider afetado por uma escrita.
void invalidarFinanceiro(void Function(ProviderOrFamily) invalidar) {
  invalidar(saldoProvider);
  invalidar(evolucaoProvider);
  invalidar(lancamentosListaProvider);
  invalidar(lancamentoProvider);
  invalidar(prestacoesProvider);
  invalidar(orcamentoProvider);
  invalidar(fornecedoresListaProvider);
  invalidar(destinacaoDetalheProvider);
}
