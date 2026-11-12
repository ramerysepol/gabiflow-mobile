import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Itens usados recentemente nos seletores (por tipo), persistidos localmente.
/// Guarda só a chave do item (id ou nome); tolera storage indisponível.
/// Porte de lib/demandas-ui/recentes.ts (web).
abstract final class RecentesBusca {
  static const maximo = 8;
  static String _chave(String tipo) => 'demandas_recentes_$tipo';

  static Future<List<String>> ler(String tipo) async {
    try {
      final p = await SharedPreferences.getInstance();
      final bruto = p.getString(_chave(tipo));
      if (bruto == null) return const [];
      final l = jsonDecode(bruto);
      return l is List
          ? l.map((e) => e.toString()).take(maximo).toList()
          : const [];
    } catch (_) {
      return const [];
    }
  }

  /// Coloca [item] no topo (sem duplicata) e limita a [maximo].
  static Future<void> registrar(String tipo, String item) async {
    try {
      final p = await SharedPreferences.getInstance();
      final atual = (await ler(tipo)).where((x) => x != item).toList();
      await p.setString(
        _chave(tipo),
        jsonEncode([item, ...atual].take(maximo).toList()),
      );
    } catch (_) {
      // storage indisponível: ignorar
    }
  }
}
