import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/canais_datasource.dart';
import '../../data/gestao_http.dart';

final canaisDataSourceProvider = Provider<CanaisDataSource>(
  (ref) => CanaisDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final canaisSociaisProvider = FutureProvider.autoDispose<CanaisSociais>(
  (ref) => ref.watch(canaisDataSourceProvider).sociais(),
);
