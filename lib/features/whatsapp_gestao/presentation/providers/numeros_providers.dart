import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/gestao_http.dart';
import '../../data/numeros_datasource.dart';
import '../../domain/numeros_logica.dart';

final numerosDataSourceProvider = Provider<NumerosDataSource>(
  (ref) => NumerosDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final numerosGabineteProvider =
    FutureProvider.autoDispose<List<NumeroGabinete>>(
      (ref) => ref.watch(numerosDataSourceProvider).numeros(),
    );

final numerosMetaBrutosProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(numerosDataSourceProvider).numerosMetaBrutos(),
    );
