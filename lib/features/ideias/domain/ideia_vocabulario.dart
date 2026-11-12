// Vocabulário do módulo de ideias legislativas, espelho de
// lib/ideias-ui/tipos.ts da web (limites, esferas, status, tipos leves).

/// Limites dos campos de texto (mesmos da web e da API).
const int limiteTemaIdeia = 100;
const int limiteTituloIdeia = 200;
const int limiteDescricaoIdeia = 4000;

class OpcaoIdeia {
  final String valor;
  final String rotulo;
  final String? detalhe;
  const OpcaoIdeia(this.valor, this.rotulo, [this.detalhe]);
}

/// Esferas oferecidas ao criar/editar (a web não oferece 'senado' no formulário).
const List<OpcaoIdeia> esferasFormulario = [
  OpcaoIdeia('municipal', 'Municipal', 'Câmara Municipal — Vereador'),
  OpcaoIdeia('estadual', 'Estadual', 'Assembleia — Deputado Estadual'),
  OpcaoIdeia('federal', 'Federal', 'Câmara dos Deputados'),
];

const Map<String, String> rotuloEsfera = {
  'municipal': 'Municipal',
  'estadual': 'Estadual',
  'federal': 'Federal',
  'senado': 'Senado',
};

/// Status na ordem do filtro da web.
const List<OpcaoIdeia> statusIdeia = [
  OpcaoIdeia('rascunho', 'Rascunho'),
  OpcaoIdeia('analisada', 'Analisada'),
  OpcaoIdeia('aprovada', 'Aprovada'),
  OpcaoIdeia('em_geracao', 'Gerando'),
  OpcaoIdeia('projeto_gerado', 'Projeto gerado'),
  OpcaoIdeia('arquivada', 'Arquivada'),
];

const List<String> temasPopulares = [
  'Educação',
  'Saúde',
  'Meio Ambiente',
  'Infraestrutura',
  'Segurança Pública',
  'Assistência Social',
  'Tecnologia',
  'Cultura',
  'Transporte',
  'Esporte',
  'Habitação',
  'Economia Local',
];

String rotuloDe(List<OpcaoIdeia> opcoes, String? valor) {
  for (final o in opcoes) {
    if (o.valor == valor) return o.rotulo;
  }
  return valor ?? '';
}

String rotuloDaEsfera(String? e) => rotuloEsfera[e] ?? (e ?? '');

/// Tipos leves aceitos por /api/ai/proposicoes (valor enviado em `tipo`).
const List<OpcaoIdeia> tiposLeves = [
  OpcaoIdeia('Indicacao', 'Indicação', 'Sugere medida ao Executivo'),
  OpcaoIdeia(
    'Requerimento_Informacao',
    'Req. de Informação',
    'Solicita dados ao Executivo',
  ),
  OpcaoIdeia(
    'Requerimento_Convocacao',
    'Req. de Convocação',
    'Convoca autoridade à Casa',
  ),
  OpcaoIdeia(
    'Requerimento_Audiencia',
    'Req. Audiência Pública',
    'Solicita audiência pública',
  ),
  OpcaoIdeia(
    'Requerimento_Urgencia',
    'Req. de Urgência',
    'Pede votação em urgência',
  ),
  OpcaoIdeia(
    'Mocao_Reconhecimento',
    'Moção de Reconhecimento',
    'Homenageia pessoa/entidade',
  ),
  OpcaoIdeia('Mocao_Repudio', 'Moção de Repúdio', 'Manifesta repúdio formal'),
  OpcaoIdeia('Discurso', 'Discurso', 'Discurso para tribuna'),
];

const List<String> _tiposLevesMotor = [
  'Indicacao',
  'Requerimento',
  'Mocao',
  'Discurso',
];

/// Verdadeiro quando o Motor recomenda um instrumento "leve" (não PL).
bool motorRecomendaLeve(String? tipoProposicao, String? recomendacaoMotor) {
  if (recomendacaoMotor == 'bloquear' ||
      recomendacaoMotor == 'converter_indicacao') {
    return true;
  }
  return tipoProposicao != null && _tiposLevesMotor.contains(tipoProposicao);
}

/// Tipo leve sugerido a partir do `tipo_recomendado` do Motor (como o modal web).
String tipoLevePadrao(String? tipoRecomendado) =>
    tipoRecomendado == 'Requerimento' ? 'Requerimento_Informacao' : 'Indicacao';
