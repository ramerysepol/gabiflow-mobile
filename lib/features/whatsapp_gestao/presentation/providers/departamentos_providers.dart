import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/departamentos_datasource.dart';
import '../../data/gestao_http.dart';
import '../../domain/departamento_logica.dart';

final departamentosDataSourceProvider = Provider<DepartamentosDataSource>(
  (ref) => DepartamentosDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final departamentosProvider = FutureProvider.autoDispose<List<Departamento>>(
  (ref) => ref.watch(departamentosDataSourceProvider).listar(),
);

final usuariosDepartamentoProvider =
    FutureProvider.autoDispose<List<MembroDepartamento>>(
      (ref) => ref.watch(departamentosDataSourceProvider).usuarios(),
    );
