import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import 'etiquetas_repositorio.dart';
import 'ia_repositorio.dart';
import 'qrcode_repositorio.dart';
import 'regimentos_repositorio.dart';
import 'seguranca_repositorio.dart';

final segurancaRepositorioProvider = Provider<SegurancaRepositorio>(
  (ref) => SegurancaRepositorio(ref.watch(apiClientProvider)),
);
final iaRepositorioProvider = Provider<IaRepositorio>(
  (ref) => IaRepositorio(ref.watch(apiClientProvider)),
);
final regimentosRepositorioProvider = Provider<RegimentosRepositorio>(
  (ref) => RegimentosRepositorio(ref.watch(apiClientProvider)),
);
final etiquetasRepositorioProvider = Provider<EtiquetasRepositorio>(
  (ref) => EtiquetasRepositorio(ref.watch(apiClientProvider)),
);
final qrcodeRepositorioProvider = Provider<QrcodeRepositorio>(
  (ref) => QrcodeRepositorio(ref.watch(apiClientProvider)),
);
