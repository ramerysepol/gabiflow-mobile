import '../../ideias/domain/ideia_vocabulario.dart';
import 'json_ler.dart';

/// Tipos leves oferecidos (os mesmos 8 do GerarProposicaoModal da web).
const List<OpcaoIdeia> tiposLevesProjeto = tiposLeves;

/// Tipo pre-selecionado: o sugerido pelo Motor (`tipo_recomendado`).
String tipoLeveSugerido(Map<String, dynamic>? analise) =>
    tipoLevePadrao(texto(analise?['tipo_recomendado']));

/// Rotulo do botao apos o bloqueio ("Gerar como Indicação").
String rotuloGerarComo(Map<String, dynamic>? analise) {
  final rec = texto(analise?['tipo_recomendado']);
  final r = (rec == null || rec == 'PL') ? 'Indicação' : rec;
  return 'Gerar como ${r == 'Mocao'
      ? 'Moção'
      : r == 'Indicacao'
      ? 'Indicação'
      : r}';
}

/// Corpo do POST /api/ai/proposicoes (mesmos campos que a web envia).
Map<String, dynamic> corpoProposicaoLeve({
  required String tema,
  required String descricao,
  required String esfera,
  required String tipo,
  int? ideiaId,
  Map<String, dynamic>? analise,
}) {
  final tituloOuDescricao = descricao.trim().isEmpty ? tema : descricao;
  return {
    'tema': tema.trim(),
    'descricao': tituloOuDescricao.trim(),
    'esfera': esfera,
    'tipo': tipo,
    if (ideiaId != null) 'ideia_legislativa_id': ideiaId,
    if (analise != null)
      'analise_motor': {
        'tipo_recomendado': texto(analise['tipo_recomendado']),
        'mensagem_assessor': texto(analise['mensagem_assessor']),
        'motivo_conversao': texto(analise['motivo_conversao']),
      },
  };
}

/// Resposta de POST /api/ai/proposicoes.
class ProposicaoLeveGerada {
  const ProposicaoLeveGerada({
    required this.titulo,
    required this.ementa,
    this.projetoId,
    this.avisoSimilar,
  });
  final String titulo;
  final String ementa;
  final int? projetoId;
  final String? avisoSimilar;

  factory ProposicaoLeveGerada.fromJson(Map<String, dynamic> j) =>
      ProposicaoLeveGerada(
        titulo: texto(j['titulo']) ?? '',
        ementa: texto(j['ementa']) ?? '',
        projetoId: inteiro(j['projeto_id']),
        avisoSimilar: texto(j['aviso_similar']),
      );
}
