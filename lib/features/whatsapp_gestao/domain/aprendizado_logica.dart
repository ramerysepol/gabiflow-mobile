// IA Auto-Aprendiz (web: app/dashboard/whatsapp/ai-learning/page.tsx).
import 'dart:convert';

double _d(dynamic v) => (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);
int _i(dynamic v) => (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

/// 0.734 -> "73%"
String fracaoPercentual(num? v) => '${((v ?? 0) * 100).round()}%';

enum NivelQualidade { boa, media, ruim }

/// Mesma regra de cores da web (>=0.7 verde, >=0.4 amarelo).
NivelQualidade nivelQualidade(num? q) {
  final v = q ?? 0;
  return v >= 0.7
      ? NivelQualidade.boa
      : (v >= 0.4 ? NivelQualidade.media : NivelQualidade.ruim);
}

/// Taxa de aceitacao: alta e boa. Taxa de transferencia ([inverso]): baixa e boa.
NivelQualidade nivelTaxa(double r, {bool inverso = false}) {
  final bom = inverso ? r < 0.3 : r >= 0.7;
  final medio = inverso ? r < 0.5 : r >= 0.4;
  return bom
      ? NivelQualidade.boa
      : (medio ? NivelQualidade.media : NivelQualidade.ruim);
}

class IndicadoresIa {
  const IndicadoresIa({
    this.sugestoes = 0,
    this.aceitas = 0,
    this.taxaAceitacao = 0,
    this.taxaTransferencia = 0,
    this.totalQa = 0,
    this.clusters = 0,
    this.artigosAprovados = 0,
    this.artigosPendentes = 0,
  });
  final int sugestoes;
  final int aceitas;
  final double taxaAceitacao;
  final double taxaTransferencia;
  final int totalQa;
  final int clusters;
  final int artigosAprovados;
  final int artigosPendentes;

  factory IndicadoresIa.fromData(Map<String, dynamic> data) {
    final ov = data['overview'] is Map
        ? (data['overview'] as Map).cast<String, dynamic>()
        : data;
    Map<String, dynamic> m(String k) => ov[k] is Map
        ? (ov[k] as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final fb = m('feedback'),
        ln = m('learning'),
        kn = m('knowledge'),
        bp = m('botPerformance');
    return IndicadoresIa(
      sugestoes: _i(fb['total']),
      aceitas: _i(fb['accepted']),
      taxaAceitacao: _d(fb['acceptanceRate']),
      taxaTransferencia: _d(bp['transferRate']),
      totalQa: _i(ln['totalQA']),
      clusters: _i(ln['totalClusters']),
      artigosAprovados: _i(kn['approvedDrafts']),
      artigosPendentes: _i(kn['pendingDrafts']),
    );
  }
}

class RascunhoConhecimento {
  const RascunhoConhecimento({
    required this.id,
    required this.titulo,
    required this.conteudo,
    required this.categoria,
    required this.tags,
    required this.qaOrigem,
    required this.qualidade,
  });
  final int id;
  final String titulo;
  final String conteudo;
  final String categoria;
  final List<String> tags;
  final int qaOrigem;
  final double qualidade;

  factory RascunhoConhecimento.fromJson(Map<String, dynamic> j) =>
      RascunhoConhecimento(
        id: _i(j['id']),
        titulo: '${j['titulo'] ?? ''}',
        conteudo: '${j['conteudo'] ?? ''}',
        categoria: '${j['categoria'] ?? ''}',
        tags: j['tags'] is List
            ? [for (final t in (j['tags'] as List)) '$t']
            : const [],
        qaOrigem: _i(j['source_qa_count']),
        qualidade: _d(j['avg_source_quality']),
      );
}

class ClusterPerguntas {
  const ClusterPerguntas(this.id, this.pergunta, this.qa, this.qualidade);
  final int id;
  final String pergunta;
  final int qa;
  final double qualidade;

  factory ClusterPerguntas.fromJson(Map<String, dynamic> j) => ClusterPerguntas(
    _i(j['id']),
    '${j['representativeQuestion'] ?? j['representative_question'] ?? ''}',
    _i(j['qaCount'] ?? j['qa_count']),
    _d(j['avgQuality'] ?? j['avg_quality']),
  );
}

class MelhoriaSugerida {
  const MelhoriaSugerida(this.id, this.tipo, this.texto, this.ocorrencias);
  final int id;
  final String tipo;
  final String texto;
  final int? ocorrencias;

  bool get lacuna => tipo == 'knowledge_gap';

  /// O servidor devolve `{id,type,description,suggestedAction,evidence}`; a
  /// pergunta e as ocorrencias ficam em `evidence.question` / `.occurrences`
  /// (jsonb, as vezes como texto). Campos planos antigos seguem como reserva.
  factory MelhoriaSugerida.fromJson(Map<String, dynamic> j) {
    var ev = j['evidence'];
    if (ev is String) {
      try {
        ev = jsonDecode(ev);
      } catch (_) {
        ev = null;
      }
    }
    final evidencia = ev is Map ? ev : const <String, dynamic>{};
    String texto(Object? v) => v == null ? '' : '$v'.trim();
    final q = [
      texto(evidencia['question']),
      texto(j['question']),
      texto(j['description']),
    ].firstWhere((t) => t.isNotEmpty, orElse: () => '');
    final oc = evidencia['occurrences'] ?? j['occurrence_count'];
    return MelhoriaSugerida(
      _i(j['id']),
      '${j['type'] ?? ''}',
      q,
      oc == null ? null : _i(oc),
    );
  }
}

/// A web so exibe as melhorias do tipo "knowledge_gap" (lacunas).
List<MelhoriaSugerida> soLacunas(List<MelhoriaSugerida> l) =>
    l.where((m) => m.lacuna).toList();
