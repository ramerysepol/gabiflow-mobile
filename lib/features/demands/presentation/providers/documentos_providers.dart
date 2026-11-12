import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/documentos_datasource.dart';
import '../../data/datasources/usuarios_datasource.dart';
import '../../data/models/documento_model.dart';
import '../../domain/usuario_logica.dart';

final documentosDataSourceProvider = Provider<DocumentosDataSource>(
  (ref) => DocumentosDataSource(ref.watch(apiClientProvider)),
);

final usuariosDataSourceProvider = Provider<UsuariosDataSource>(
  (ref) => UsuariosDataSource(ref.watch(apiClientProvider)),
);

final documentosDaDemandaProvider = FutureProvider.autoDispose
    .family<List<DocumentoResumo>, int>(
      (ref, demandaId) =>
          ref.watch(documentosDataSourceProvider).listarDaDemanda(demandaId),
    );

final papeisUsuarioProvider = FutureProvider.autoDispose<List<PapelUsuario>>(
  (ref) => ref.watch(usuariosDataSourceProvider).papeis(),
);
