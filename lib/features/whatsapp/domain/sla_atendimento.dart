// Cronometro de SLA — espelho de chat/SLATimer.tsx (web).
// 1a resposta pendente tem prioridade sobre a resolucao. A porcentagem de
// tempo restante usa duracao total presumida (30 min / 8 h), como a web,
// porque a API nao devolve a duracao da meta.

class SlaAtivo {
  final String rotulo; // '1ª Resp' | 'Resolução'
  final Duration restante; // negativo = violado
  final bool violado;
  final double pct; // 0..1 de tempo restante
  final bool pulsar;
  const SlaAtivo({
    required this.rotulo,
    required this.restante,
    required this.violado,
    required this.pct,
    required this.pulsar,
  });
}

class SlaMetas {
  final DateTime? primeiraRespostaMeta;
  final bool? primeiraRespostaCumprida;
  final DateTime? resolucaoMeta;
  final bool? resolucaoCumprida;
  const SlaMetas({
    this.primeiraRespostaMeta,
    this.primeiraRespostaCumprida,
    this.resolucaoMeta,
    this.resolucaoCumprida,
  });

  bool get temMetas => primeiraRespostaMeta != null || resolucaoMeta != null;

  /// Todas as metas existentes cumpridas (mostra so o check verde).
  bool get todasCumpridas =>
      temMetas &&
      (primeiraRespostaCumprida == true || primeiraRespostaMeta == null) &&
      (resolucaoCumprida == true || resolucaoMeta == null);
}

const _duracaoPrimeiraResposta = Duration(minutes: 30);
const _duracaoResolucao = Duration(hours: 8);

SlaAtivo? calcularSlaAtivo(SlaMetas m, DateTime agora) {
  if (m.primeiraRespostaMeta != null && m.primeiraRespostaCumprida != true) {
    return _montar(
      '1ª Resp',
      m.primeiraRespostaMeta!,
      _duracaoPrimeiraResposta,
      agora,
    );
  }
  if (m.resolucaoMeta != null && m.resolucaoCumprida != true) {
    return _montar('Resolução', m.resolucaoMeta!, _duracaoResolucao, agora);
  }
  return null;
}

SlaAtivo _montar(String rotulo, DateTime meta, Duration total, DateTime agora) {
  final restante = meta.difference(agora);
  final violado = restante.isNegative;
  final pct = (restante.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
  return SlaAtivo(
    rotulo: rotulo,
    restante: restante,
    violado: violado,
    pct: pct,
    pulsar: pct < 0.25 || violado,
  );
}

/// "1h 05m" quando >= 1h, senao "MM:SS" (valor absoluto; o sinal fica a cargo
/// de quem exibe).
String formatarRestanteSla(Duration d) {
  final s = d.abs().inSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final seg = s % 60;
  String dois(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '${h}h ${dois(m)}m' : '${dois(m)}:${dois(seg)}';
}

/// 0 = verde, 1 = amarelo, 2 = vermelho (mesmos limiares da web).
int nivelCorSla(SlaAtivo a) {
  if (a.violado) return 2;
  if (a.pct > 0.5) return 0;
  if (a.pct > 0.25) return 1;
  return 2;
}
