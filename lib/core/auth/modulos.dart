import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';

/// Chaves de modulo do tenant (as mesmas de lib/tenant-features.ts no painel).
abstract final class Modulos {
  static const whatsapp = 'whatsapp';
  static const eventos = 'events';
  static const documentos = 'documents';
  static const financeiro = 'financeiro';
  static const emendas = 'emendas';
  static const legislativo = 'legislativo';
}

/// Regra pura: modulo habilitado quando [features] e' nulo/vazio, a chave nao
/// existe ou o valor nao e' `false`. So `false` explicito desliga.
bool moduloHabilitado(Map<String, bool>? features, String chave) {
  if (features == null) return true;
  return features[chave] != false;
}

/// True quando o modulo [chave] esta habilitado para o tenant do usuario.
/// Combine com `temPermissaoProvider`: o atalho so aparece com os dois.
final moduloHabilitadoProvider = Provider.family<bool, String>((ref, chave) {
  final features = ref.watch(authProvider.select((s) => s.user?.features));
  return moduloHabilitado(features, chave);
});
