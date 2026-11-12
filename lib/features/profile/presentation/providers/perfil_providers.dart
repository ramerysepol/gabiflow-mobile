import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/perfil_repositorio.dart';

final perfilRepositorioProvider = Provider<PerfilRepositorio>(
  (ref) => PerfilRepositorio(ref.watch(apiClientProvider)),
);
