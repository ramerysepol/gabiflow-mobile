import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/providers/core_providers.dart';

/// Alertas nao lidos do Legislativo (badge do atalho, como no menu web).
/// Barato: pede 1 item e le `naoLidos`. Falha silenciosa (sem badge); so
/// consulta quando o usuario tem permissao e o modulo esta ativo.
final legislativoNaoLidosProvider = FutureProvider<int>((ref) async {
  final pode =
      ref.watch(temPermissaoProvider(Permissoes.legislativoVer)) &&
      ref.watch(moduloHabilitadoProvider(Modulos.legislativo));
  if (!pode) return 0;
  try {
    final r = await ref
        .watch(apiClientProvider)
        .get<Map<String, dynamic>>(
          '/api/mobile/legislativo/alertas',
          queryParameters: {'lido': 0, 'limite': 1},
        );
    final raw = r.data;
    final dados = raw?['data'];
    final v = (dados is Map ? dados['naoLidos'] : null) ?? raw?['naoLidos'];
    return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  } catch (_) {
    return 0;
  }
});
