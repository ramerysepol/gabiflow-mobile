import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../electoral_data/data/services/geo_service.dart';
import '../../../electoral_data/data/ufs_config.dart';

/// Malha municipal da UF (mesmo GeoService/TopoJSON dos Dados Eleitorais).
/// Lista vazia quando a UF não tem malha no app; erro de leitura propaga.
final malhaMunicipiosProvider =
    FutureProvider.family<List<MunicipioFeature>, String>((ref, uf) async {
      if (!ufDisponivel(uf)) return const [];
      return GeoService.instance.getFeatures(
        assetPath: getUFConfig(uf).assetPath,
      );
    });
