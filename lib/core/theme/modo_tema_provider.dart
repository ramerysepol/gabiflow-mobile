import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/core_providers.dart';
import '../services/storage_service.dart';
import 'aparencia_resolvida.dart';
import 'preferencias_aparencia_provider.dart';
import 'tenant_theme_provider.dart';

/// Converte o texto salvo (light|dark|system) em [ThemeMode]; qualquer outro
/// valor (ou nenhum) segue o sistema — o padrão de quem nunca configurou.
ThemeMode modoDeTextoSalvo(String? valor) => switch (valor) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

String textoDeModo(ThemeMode modo) => switch (modo) {
  ThemeMode.light => 'light',
  ThemeMode.dark => 'dark',
  ThemeMode.system => 'system',
};

/// Modo claro/escuro/sistema. Persistido localmente (SharedPreferences) para
/// valer já na abertura, antes do login terminar; o servidor é a fonte quando
/// há sessão ([sincronizarDoServidor]).
class ModoTemaNotifier extends StateNotifier<ThemeMode> {
  ModoTemaNotifier(this._ref)
    : super(modoDeTextoSalvo(StorageService.getThemeMode()));

  final Ref _ref;

  /// Aplica na hora e guarda no aparelho.
  Future<void> definir(ThemeMode modo) async {
    state = modo;
    try {
      await StorageService.saveThemeMode(textoDeModo(modo));
    } catch (_) {}
  }

  /// Volta ao padrão (modo do sistema) e apaga o que ficou gravado.
  Future<void> restaurarPadrao() async {
    state = ThemeMode.system;
    try {
      await StorageService.removerThemeMode();
    } catch (_) {}
  }

  /// Após o login: traz modo, cor e preferências salvos no servidor. Sem
  /// `appearance` (nulo/ausente) vale o PADRÃO — nunca o tema do usuário
  /// anterior. Silencioso se a chamada falhar.
  Future<void> sincronizarDoServidor() async {
    try {
      final res = await _ref
          .read(apiClientProvider)
          .get<dynamic>('/api/mobile/settings/appearance');
      final corpo = res.data;
      if (res.statusCode != 200 || corpo is! Map || corpo['success'] != true) {
        return;
      }
      final r = resolverAparencia((corpo['data'] as Map?)?['appearance']);
      await definir(r.modo);
      final config = await StorageService.getTenantConfig();
      _ref
          .read(tenantSeedProvider.notifier)
          .definir(r.cor ?? corPadraoDoGabinete(config));
      await _ref
          .read(preferenciasAparenciaProvider.notifier)
          .definir(r.preferencias);
    } catch (_) {}
  }
}

final modoTemaProvider = StateNotifierProvider<ModoTemaNotifier, ThemeMode>(
  (ref) => ModoTemaNotifier(ref),
);
