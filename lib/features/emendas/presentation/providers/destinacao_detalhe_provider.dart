import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/destinacao_detalhe_modelos.dart';
import 'emendas_providers.dart';

final destinacaoDetalheProvider = FutureProvider.autoDispose
    .family<DestinacaoDetalhe, int>(
      (ref, id) => ref.watch(emendasDataSourceProvider).detalhe(id),
    );
