import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/gestao_http.dart';
import '../../data/templates_datasource.dart';
import '../../domain/template_logica.dart';

final templatesDataSourceProvider = Provider<TemplatesDataSource>((ref) {
  final api = ref.watch(apiClientProvider);
  return TemplatesDataSource(GestaoHttp(api), api);
});

final templatesMetaProvider = FutureProvider.autoDispose<List<TemplateMeta>>(
  (ref) => ref.watch(templatesDataSourceProvider).listar(),
);

final filtroTemplateProvider = StateProvider.autoDispose<String?>(
  (ref) => null,
);
