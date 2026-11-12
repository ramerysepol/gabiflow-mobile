import 'package:shared_preferences/shared_preferences.dart';

/// Preferências do comparativo (equivalente ao localStorage da web).
class ComparativoPrefs {
  const ComparativoPrefs._();

  static const _chaveVisaoSecoes = 'eleitoral_comparar_visao_secoes';

  /// Visão das seções: 'zona' (padrão) ou 'secao'.
  static Future<String> lerVisaoSecoes() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getString(_chaveVisaoSecoes);
      return v == 'secao' ? 'secao' : 'zona';
    } catch (_) {
      return 'zona';
    }
  }

  static Future<void> salvarVisaoSecoes(String visao) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_chaveVisaoSecoes, visao);
    } catch (_) {}
  }
}
