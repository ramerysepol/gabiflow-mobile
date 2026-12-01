import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'ufs_config.dart';

/// UFs liberadas quando não há resposta do servidor nem cache local.
const Set<String> ufsHabilitadasPadrao = {'BA', 'SP'};

/// Todas as UFs da federação (27), na ordem do seletor.
const List<String> todasAsUfs = [
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', //
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
  'SP', 'SE', 'TO',
];

/// UF habilitada = tem mapa embutido (ufsConfig) E o servidor tem dados dela.
///
/// [doServidor]: `data.ufs` de /api/mobile/eleitoral/filtros (nulo/vazio = sem
/// resposta útil). [doCache]: última lista conhecida. Sem nenhum dos dois,
/// vale [ufsHabilitadasPadrao].
Set<String> resolverUfsHabilitadas({
  Iterable<String>? doServidor,
  Iterable<String>? doCache,
}) {
  Set<String> normaliza(Iterable<String> l) =>
      l.map((e) => e.toUpperCase().trim()).where(ufDisponivel).toSet();

  if (doServidor != null && doServidor.isNotEmpty) {
    return normaliza(doServidor);
  }
  if (doCache != null && doCache.isNotEmpty) return normaliza(doCache);
  return ufsHabilitadasPadrao;
}

/// Última lista de UFs conhecida do servidor (Hive, mesma caixa da eleição).
class UfsHabilitadasCache {
  const UfsHabilitadasCache._();

  static const _caixa = 'electoral_selection';
  static const _chave = 'ufs_habilitadas';

  static List<String>? ler() {
    try {
      final raw = Hive.box<dynamic>(_caixa).get(_chave) as String?;
      if (raw == null) return null;
      return (jsonDecode(raw) as List).map((e) => e.toString()).toList();
    } catch (_) {
      return null; // caixa fechada (testes) ou conteúdo inválido
    }
  }

  static Future<void> salvar(List<String> ufs) async {
    if (ufs.isEmpty) return;
    try {
      await Hive.box<dynamic>(_caixa).put(_chave, jsonEncode(ufs));
    } catch (_) {}
  }
}
