import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/cadastros_datasource.dart';
import '../../data/datasources/ceap_datasource.dart';
import '../../data/datasources/fornecedores_datasource.dart';
import '../../data/datasources/nota_datasource.dart';
import '../../data/datasources/orcamento_datasource.dart';
import '../../data/datasources/prestacoes_datasource.dart';
import '../../data/models/cadastro_models.dart';
import '../../data/models/config_models.dart';
import '../../data/models/fornecedor_models.dart';
import '../../data/models/orcamento_models.dart';
import '../../data/models/prestacao_models.dart';

// Fase B: prestacoes, fornecedores, orcamento, CEAP/configuracoes e nota.

final prestacoesDataSourceProvider = Provider<PrestacoesDataSource>(
  (ref) => PrestacoesDataSource(ref.watch(apiClientProvider)),
);
final fornecedoresDataSourceProvider = Provider<FornecedoresDataSource>(
  (ref) => FornecedoresDataSource(ref.watch(apiClientProvider)),
);
final orcamentoDataSourceProvider = Provider<OrcamentoDataSource>(
  (ref) => OrcamentoDataSource(ref.watch(apiClientProvider)),
);
final ceapDataSourceProvider = Provider<CeapDataSource>(
  (ref) => CeapDataSource(ref.watch(apiClientProvider)),
);
final cadastrosDataSourceProvider = Provider<CadastrosDataSource>(
  (ref) => CadastrosDataSource(ref.watch(apiClientProvider)),
);
final notaDataSourceProvider = Provider<NotaDataSource>(
  (ref) => NotaDataSource(ref.watch(apiClientProvider)),
);

/// Chave da lista de prestacoes (verba + ano).
typedef ChavePrestacoes = ({int verba, int ano});

final prestacoesProvider = FutureProvider.autoDispose
    .family<List<Prestacao>, ChavePrestacoes>(
      (ref, k) => ref
          .watch(prestacoesDataSourceProvider)
          .listar(verba: k.verba, ano: k.ano),
    );

/// Chave da lista de fornecedores (busca + inclui inativos).
typedef ChaveFornecedores = ({String q, bool soAtivos});

final fornecedoresListaProvider = FutureProvider.autoDispose
    .family<List<Fornecedor>, ChaveFornecedores>(
      (ref, k) => ref
          .watch(fornecedoresDataSourceProvider)
          .listar(q: k.q, soAtivos: k.soAtivos),
    );

final orcamentoProvider = FutureProvider.autoDispose.family<Orcamento, int>(
  (ref, ano) => ref.watch(orcamentoDataSourceProvider).obter(ano),
);

/// Configuracao do modulo (esfera, CEAP, fechamento).
final financeiroConfigProvider = FutureProvider.autoDispose<FinanceiroConfig>(
  (ref) => ref.watch(ceapDataSourceProvider).config(),
);

final importacoesCeapProvider =
    FutureProvider.autoDispose<List<ImportacaoCeap>>(
      (ref) => ref.watch(ceapDataSourceProvider).historico(),
    );

/// Verbas (todas, com tetos) e contas (todas) para as configuracoes.
final verbasConfigProvider = FutureProvider.autoDispose<List<VerbaCadastro>>(
  (ref) => ref.watch(cadastrosDataSourceProvider).verbas(),
);
final contasConfigProvider = FutureProvider.autoDispose<List<ContaFinanceira>>(
  (ref) => ref.watch(cadastrosDataSourceProvider).contas(),
);
