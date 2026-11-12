import 'situacao_ia.dart';

String? _texto(Object? v) =>
    v is String && v.trim().isNotEmpty ? v.trim() : null;

DateTime? _data(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// Uma chave de IA com problema (item de `alertas` em /api/mobile/ai/saude).
class AlertaIa {
  const AlertaIa({
    required this.origem,
    required this.provedor,
    required this.situacao,
    this.desde,
    this.verificadoEm,
    this.mensagem = '',
    this.modulosAfetados = const [],
  });

  /// `bot` ou `hub`.
  final String origem;

  /// `openai` ou `anthropic`.
  final String provedor;
  final SituacaoIa situacao;
  final DateTime? desde;
  final DateTime? verificadoEm;
  final String mensagem;
  final List<String> modulosAfetados;

  /// Identifica a chave (origem + provedor).
  String get chave => '$origem:$provedor';

  /// Tolerante: campos ausentes/nulos/de tipo errado não derrubam a leitura.
  factory AlertaIa.deJson(Map<String, dynamic> j) {
    final mods = j['modulosAfetados'];
    return AlertaIa(
      origem: _texto(j['origem']) ?? 'hub',
      provedor: _texto(j['provedor']) ?? 'openai',
      situacao: SituacaoIa.deTexto(j['situacao']),
      desde: _data(j['desde']),
      verificadoEm: _data(j['verificadoEm']),
      mensagem: _texto(j['mensagem']) ?? '',
      modulosAfetados: mods is List
          ? [
              for (final m in mods)
                if (_texto(m) != null) _texto(m)!,
            ]
          : const [],
    );
  }
}

/// Resposta de /api/mobile/ai/saude.
///
/// [completa] é verdadeiro quando o servidor mandou a lista `alertas` (usuário
/// que configura a IA); do contrário só há [pior].
class SaudeIa {
  const SaudeIa({
    this.alertas = const [],
    this.pior = SituacaoIa.ok,
    this.completa = false,
    this.verificadoEm,
  });

  static const vazia = SaudeIa();

  final List<AlertaIa> alertas;
  final SituacaoIa pior;
  final bool completa;
  final DateTime? verificadoEm;

  factory SaudeIa.deJson(Map<String, dynamic> j) {
    final lista = j['alertas'];
    final alertas = lista is List
        ? [
            for (final a in lista)
              if (a is Map) AlertaIa.deJson(Map<String, dynamic>.from(a)),
          ]
        : <AlertaIa>[];
    // Só aparecem chaves com problema; ignora o que não é problema por segurança.
    final comProblema = alertas.where((a) => a.situacao.eProblema).toList()
      ..sort((a, b) => b.situacao.gravidade.compareTo(a.situacao.gravidade));
    return SaudeIa(
      alertas: comProblema,
      pior: j.containsKey('pior')
          ? SituacaoIa.deTexto(j['pior'])
          : (comProblema.isEmpty ? SituacaoIa.ok : comProblema.first.situacao),
      completa: lista is List,
      verificadoEm: _data(j['verificadoEm']),
    );
  }
}
