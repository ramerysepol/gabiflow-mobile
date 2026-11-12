import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preferencias_aparencia.dart';

const _chaveDensidade = 'aparencia_density';
const _chaveRaio = 'aparencia_radius';
const _chaveFonte = 'aparencia_fontSize';

/// Densidade, raio e fonte. Guardados no aparelho para valer já na abertura;
/// o servidor é a fonte quando há sessão (ver `sincronizarDoServidor`).
class PreferenciasAparenciaNotifier
    extends StateNotifier<PreferenciasAparencia> {
  PreferenciasAparenciaNotifier() : super(PreferenciasAparencia.padrao) {
    unawaited(_carregarLocal());
  }

  Future<void> _carregarLocal() async {
    try {
      final p = await SharedPreferences.getInstance();
      final lidas = PreferenciasAparencia(
        densidade: DensidadeApp.ler(p.getString(_chaveDensidade)),
        raio: RaioApp.ler(p.getString(_chaveRaio)),
        fonte: FonteApp.ler(p.getString(_chaveFonte)),
      );
      // Não atropela escolha feita antes da leitura terminar.
      state = lidas.mesclar(state);
    } catch (_) {}
  }

  Future<void> definir(PreferenciasAparencia novas) async {
    state = novas;
    try {
      final p = await SharedPreferences.getInstance();
      Future<void> grava(String k, String? v) async =>
          v == null ? p.remove(k) : p.setString(k, v);
      await grava(_chaveDensidade, novas.densidade?.valor);
      await grava(_chaveRaio, novas.raio?.valor);
      await grava(_chaveFonte, novas.fonte?.valor);
    } catch (_) {}
  }

  /// Densidade, cantos e fonte voltam ao padrão (e somem do aparelho).
  Future<void> restaurarPadrao() => definir(PreferenciasAparencia.padrao);
}

final preferenciasAparenciaProvider =
    StateNotifierProvider<PreferenciasAparenciaNotifier, PreferenciasAparencia>(
      (ref) => PreferenciasAparenciaNotifier(),
    );
