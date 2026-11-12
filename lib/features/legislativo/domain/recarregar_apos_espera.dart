// Depois de avisar que o servidor segue trabalhando, recarrega o estado com
// novas tentativas espaçadas (o resultado pode demorar a aparecer).

Future<void> recarregarComTentativas(
  Future<void> Function() recarregar, {
  required bool Function() ativo,
  Duration espera = const Duration(seconds: 6),
  int tentativas = 3,
  Future<void> Function(Duration) aguardar = _aguardar,
}) async {
  for (var i = 0; i < tentativas; i++) {
    await aguardar(espera);
    if (!ativo()) return;
    try {
      await recarregar();
    } catch (_) {
      // tenta de novo na próxima rodada
    }
  }
}

Future<void> _aguardar(Duration d) => Future<void>.delayed(d);
