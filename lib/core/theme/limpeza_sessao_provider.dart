import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/limpeza_sessao.dart';
import 'aparencia_resolvida.dart';
import 'modo_tema_provider.dart';
import 'preferencias_aparencia_provider.dart';
import 'tenant_theme_provider.dart';

/// Chamada no logout, na sessão expirada e na troca de gabinete: devolve
/// modo claro/escuro, cor, densidade, cantos e fonte ao padrão (em memória e
/// no aparelho) e apaga as demais preferências do usuário.
final limpezaDeSessaoProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    await LimpezaSessao.limparPreferenciasDoUsuario();
    await ref.read(modoTemaProvider.notifier).restaurarPadrao();
    await ref.read(preferenciasAparenciaProvider.notifier).restaurarPadrao();
    final config = await LimpezaSessao.restaurarCorDoConfig();
    ref.read(tenantSeedProvider.notifier).definir(corPadraoDoGabinete(config));
  },
);
