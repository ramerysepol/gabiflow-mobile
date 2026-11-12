import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/casa_config_model.dart';
import 'legislativo_providers.dart';

/// Casa legislativa do gabinete (GET /casa).
final casaProvider = FutureProvider.autoDispose<Casa>(
  (ref) => ref.watch(gestaoDataSourceProvider).casa(),
);

/// Configuracao do modulo (GET /config).
final configLegislativoProvider = FutureProvider.autoDispose<ConfigLegislativo>(
  (ref) => ref.watch(gestaoDataSourceProvider).config(),
);
