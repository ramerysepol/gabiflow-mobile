import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/dica_arrasto.dart';
import 'acesso_rapido_provider.dart';

class EstadoDicaArrasto {
  const EstadoDicaArrasto({this.mostrar = false});
  final bool mostrar;
}

/// Conta quantas vezes a dica apareceu (por usuario e gabinete) e some de vez
/// quando o usuario arrasta alguma coisa.
class DicaArrastoNotifier extends StateNotifier<EstadoDicaArrasto> {
  DicaArrastoNotifier(String? chaveBase)
    : _chave = chaveBase == null ? null : chaveDicaArrasto(chaveBase),
      super(const EstadoDicaArrasto()) {
    if (_chave != null) unawaited(_carregar());
  }

  final String? _chave;

  Future<void> _carregar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final vezes = p.getInt(_chave!);
      final mostrar = deveMostrarDica(vezes);
      if (mostrar) await p.setInt(_chave, (vezes ?? 0) + 1);
      if (mounted) state = EstadoDicaArrasto(mostrar: mostrar);
    } catch (_) {}
  }

  /// O usuario arrastou algo: a dica nao precisa mais aparecer.
  Future<void> marcarUsada() async {
    final chave = _chave;
    if (chave == null) return;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(chave, dicaUsada);
    } catch (_) {}
  }
}

final dicaArrastoProvider =
    StateNotifierProvider<DicaArrastoNotifier, EstadoDicaArrasto>(
      (ref) => DicaArrastoNotifier(ref.watch(chaveAcessoRapidoProvider)),
    );
