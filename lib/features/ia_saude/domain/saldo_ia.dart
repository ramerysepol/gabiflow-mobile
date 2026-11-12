import 'situacao_ia.dart';

double? _numero(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '.'));
  return null;
}

/// Uma chave configurada com o acompanhamento de créditos (/api/mobile/ai/saldos).
/// Valores sempre em dólar (US$).
class ChaveSaldoIa {
  const ChaveSaldoIa({
    required this.origem,
    required this.provedor,
    this.rotulo = '',
    this.editavel = false,
    this.situacao = SituacaoIa.desconhecido,
    this.saldoInformadoUsd,
    this.saldoInformadoEm,
    this.alertaAbaixoDeUsd,
    this.limiteEfetivoUsd,
    this.gastoEstimadoUsd,
    this.restanteEstimadoUsd,
    this.modulosAfetados = const [],
  });

  final String origem;
  final String provedor;
  final String rotulo;
  final bool editavel;
  final SituacaoIa situacao;
  final double? saldoInformadoUsd;
  final DateTime? saldoInformadoEm;
  final double? alertaAbaixoDeUsd;
  final double? limiteEfetivoUsd;
  final double? gastoEstimadoUsd;
  final double? restanteEstimadoUsd;
  final List<String> modulosAfetados;

  bool get acompanhando => saldoInformadoUsd != null;

  /// Fração do saldo ainda disponível (0 a 1) para a barra; nulo sem dados.
  double? get fracaoRestante {
    final saldo = saldoInformadoUsd;
    final resta = restanteEstimadoUsd;
    if (saldo == null || resta == null || saldo <= 0) return null;
    return (resta / saldo).clamp(0.0, 1.0);
  }

  factory ChaveSaldoIa.deJson(Map<String, dynamic> j) {
    final mods = j['modulosAfetados'];
    final em = j['saldoInformadoEm'];
    return ChaveSaldoIa(
      origem: j['origem'] is String ? j['origem'] as String : 'hub',
      provedor: j['provedor'] is String ? j['provedor'] as String : 'openai',
      rotulo: j['rotulo'] is String ? j['rotulo'] as String : '',
      editavel: j['editavel'] == true,
      situacao: SituacaoIa.deTexto(j['situacao']),
      saldoInformadoUsd: _numero(j['saldoInformadoUsd']),
      saldoInformadoEm: em is String ? DateTime.tryParse(em)?.toLocal() : null,
      alertaAbaixoDeUsd: _numero(j['alertaAbaixoDeUsd']),
      limiteEfetivoUsd: _numero(j['limiteEfetivoUsd']),
      gastoEstimadoUsd: _numero(j['gastoEstimadoUsd']),
      restanteEstimadoUsd: _numero(j['restanteEstimadoUsd']),
      modulosAfetados: mods is List ? [for (final m in mods) '$m'] : const [],
    );
  }

  /// Lista de `data.chaves`; formato inesperado = lista vazia.
  static List<ChaveSaldoIa> listaDeData(Object? data) {
    final chaves = data is Map ? data['chaves'] : null;
    if (chaves is! List) return const [];
    return [
      for (final c in chaves)
        if (c is Map) ChaveSaldoIa.deJson(Map<String, dynamic>.from(c)),
    ];
  }
}
