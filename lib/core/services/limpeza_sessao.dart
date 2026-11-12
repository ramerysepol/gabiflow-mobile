import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'storage_service.dart';

/// Apaga do aparelho o que pertence ao usuário/gabinete que está saindo, para
/// o próximo a entrar (mesmo aparelho) não herdar tema nem dados dele.
abstract final class LimpezaSessao {
  /// Chaves de SharedPreferences que são do usuário/gabinete.
  static const chavesDoUsuario = <String>{
    AppConstants.themeKey, // modo claro/escuro
    'aparencia_density',
    'aparencia_radius',
    'aparencia_fontSize',
    'central_audios_ouvidos', // áudios do WhatsApp já ouvidos
    'acao_social_local_atendimento', // local lembrado entre fichas
  };

  /// Prefixos de chaves do usuário (ex.: buscas recentes de demandas).
  static const prefixosDoUsuario = <String>['demandas_recentes_'];

  static bool ehChaveDoUsuario(String chave) =>
      chavesDoUsuario.contains(chave) ||
      prefixosDoUsuario.any(chave.startsWith);

  static final List<void Function()> _ganchos = [];

  /// Estado em memória (ex.: cache estático) que também deve zerar no logout.
  static void registrarGancho(void Function() limpar) {
    if (!_ganchos.contains(limpar)) _ganchos.add(limpar);
  }

  /// Remove as chaves do usuário e roda os ganchos de memória.
  static Future<void> limparPreferenciasDoUsuario() async {
    for (final g in _ganchos) {
      try {
        g();
      } catch (_) {}
    }
    try {
      final p = await SharedPreferences.getInstance();
      for (final k in p.getKeys().where(ehChaveDoUsuario).toList()) {
        await p.remove(k);
      }
    } catch (_) {}
  }

  /// A config do tenant guarda a cor EFETIVA (a do usuário); no logout volta
  /// a valer a oficial do gabinete. Devolve a config já ajustada.
  static Future<Map<String, dynamic>?> restaurarCorDoConfig() async {
    try {
      final config = await StorageService.getTenantConfig();
      if (config == null) return null;
      config['primary_color'] = config['cor_gabinete'];
      await StorageService.saveTenantConfig(config);
      return config;
    } catch (_) {
      return null;
    }
  }
}
