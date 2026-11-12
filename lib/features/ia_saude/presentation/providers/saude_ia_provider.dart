import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/ia_saude_repositorio.dart';
import '../../domain/adiamento_logica.dart';
import '../../domain/alerta_ia.dart';

final iaSaudeRepositorioProvider = Provider<IaSaudeRepositorio>(
  (ref) => IaSaudeRepositorio(ref.watch(apiClientProvider)),
);

/// Estado da saúde das IAs. Falha de qualquer tipo = [saude] vazia (sem alerta).
class EstadoSaudeIa {
  const EstadoSaudeIa({this.saude = SaudeIa.vazia, this.adiamento});
  final SaudeIa saude;
  final AdiamentoIa? adiamento;

  EstadoSaudeIa comSaude(SaudeIa s) =>
      EstadoSaudeIa(saude: s, adiamento: adiamento);
}

/// Intervalo de consulta com o app aberto.
const intervaloSaudeIa = Duration(minutes: 5);

/// Único dono da consulta de saúde: carrega ao criar, ao voltar do segundo
/// plano, a cada 5 minutos e sob demanda. Vive só enquanto há sessão (o
/// provider é refeito no login/logout, o que cancela o temporizador e zera o
/// adiamento).
class SaudeIaNotifier extends StateNotifier<EstadoSaudeIa>
    with WidgetsBindingObserver {
  SaudeIaNotifier(
    this._repo, {
    required bool logado,
    DateTime Function()? agora,
    bool observarCiclo = true,
    Duration intervalo = intervaloSaudeIa,
  }) : _agora = agora ?? DateTime.now,
       _logado = logado,
       _observando = observarCiclo,
       super(const EstadoSaudeIa()) {
    if (!logado) return;
    if (observarCiclo) {
      WidgetsBinding.instance.addObserver(this);
    }
    _timer = Timer.periodic(intervalo, (_) => atualizar());
    atualizar();
  }

  final IaSaudeRepositorio _repo;
  final DateTime Function() _agora;
  final bool _logado;
  final bool _observando;
  Timer? _timer;
  Timer? _timerAdiamento;
  bool _consultando = false;
  bool _temLeituraBoa = false;

  /// Consulta de novo. Sem sessão, ou com consulta em andamento, não faz nada.
  Future<void> atualizar() async {
    if (!_logado || _consultando || !mounted) return;
    _consultando = true;
    try {
      final s = await _repo.saude();
      if (mounted) state = state.comSaude(s);
      _temLeituraBoa = true;
    } catch (e) {
      // Nunca mostra erro. Falha passageira (rede, tempo, 5xx, formato
      // estranho) mantém o último estado conhecido; só 401/403/404 zeram.
      // Na primeira leitura da sessão não há o que manter: sem alerta.
      final definitivo = e is IaSaudeErro && e.semConteudoDefinitivo;
      if (mounted && (definitivo || !_temLeituraBoa)) {
        state = state.comSaude(SaudeIa.vazia);
      }
    } finally {
      _consultando = false;
    }
  }

  /// "Lembrar depois": vale para o conjunto atual de alertas.
  void adiar() {
    final alertas = state.saude.alertas;
    if (alertas.isEmpty) return;
    final adiamento = criarAdiamento(alertas, _agora());
    state = EstadoSaudeIa(saude: state.saude, adiamento: adiamento);
    // Reavalia quando o prazo acaba (sem esperar a próxima consulta).
    _timerAdiamento?.cancel();
    _timerAdiamento = Timer(duracaoDoAdiamento(alertas), () {
      if (mounted) {
        state = EstadoSaudeIa(saude: state.saude, adiamento: state.adiamento);
      }
    });
  }

  /// A faixa está escondida pelo adiamento neste momento?
  bool get adiada =>
      faixaAdiada(state.adiamento, state.saude.alertas, _agora());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) atualizar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timerAdiamento?.cancel();
    if (_logado && _observando) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

final saudeIaProvider = StateNotifierProvider<SaudeIaNotifier, EstadoSaudeIa>((
  ref,
) {
  final logado = ref.watch(authProvider.select((s) => s.isAuthenticated));
  final usuario = ref.watch(authProvider.select((s) => s.user?.id));
  return SaudeIaNotifier(
    ref.watch(iaSaudeRepositorioProvider),
    logado: logado && usuario != null,
  );
});
