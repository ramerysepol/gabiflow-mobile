// Vocabulario do Legislativo: valores, rotulos e tom de cor (espelha
// lib/legislativo-ui/vocabulario.ts da web). Logica pura, sem Flutter.

/// Tom semantico dos chips (a web usa sky/emerald/rose/slate/amber/violet/blue/orange).
enum Tom { info, sucesso, perigo, neutro, aviso, violeta, azul, laranja }

const relacoes = ['autor', 'coautor', 'relator', 'monitorada'];
const situacoesGrupo = [
  'tramitando',
  'aprovada',
  'rejeitada',
  'arquivada',
  'transformada_norma',
  'retirada',
  'desconhecida',
];
const tiposAlerta = [
  'tramitacao',
  'pauta',
  'votacao',
  'monitorado_proposicao',
  'monitorado_emenda',
  'vinculo_pl',
  'sync_erro',
];
const posicoesBriefing = ['favoravel', 'contrario', 'atencao', 'neutro'];
const tiposProposicaoSugeridos = [
  'PL', 'PLC', 'PLP', 'PEC', 'PDL', 'PRC', //
  'REQ', 'INC', 'MOC', 'EMD', 'VET', 'MPV',
];

const _rotRelacao = {
  'autor': 'Autor',
  'coautor': 'Coautor',
  'relator': 'Relator',
  'monitorada': 'Monitorada',
};
const _rotOrigem = {
  'sync': 'Sincronizada',
  'link': 'Importada pelo link',
  'manual': 'Manual',
  'projeto_lei': 'Projeto do GabiFlow',
};
const _rotSituacao = {
  'tramitando': 'Em tramitação',
  'aprovada': 'Aprovada',
  'rejeitada': 'Rejeitada',
  'arquivada': 'Arquivada',
  'transformada_norma': 'Virou norma',
  'retirada': 'Retirada',
  'desconhecida': 'Não classificada',
};
const _rotResultado = {
  'aprovada': 'Aprovada',
  'rejeitada': 'Rejeitada',
  'simbolica': 'Simbólica',
  'prejudicada': 'Prejudicada',
  'adiada': 'Adiada',
  'desconhecido': 'Não informado',
};
const _rotVoto = {
  'sim': 'Sim',
  'nao': 'Não',
  'abstencao': 'Abstenção',
  'obstrucao': 'Obstrução',
  'ausente': 'Ausente',
  'nao_informado': 'Não informado',
};
const _rotAlerta = {
  'tramitacao': 'Tramitação',
  'pauta': 'Entrou em pauta',
  'votacao': 'Votação',
  'monitorado_proposicao': 'Proposição de monitorado',
  'monitorado_emenda': 'Emenda para sua base',
  'vinculo_pl': 'Projeto vinculado',
  'sync_erro': 'Falha de sincronização',
};
const _rotTipoSessao = {
  'deliberativa': 'Sessão deliberativa',
  'nao_deliberativa': 'Sessão não deliberativa',
  'comissao': 'Reunião de comissão',
  'solene': 'Sessão solene',
  'outra': 'Outra',
};
const _rotStatusBriefing = {
  'gerando': 'Gerando',
  'pronto': 'Pronto',
  'erro': 'Erro',
};
const _rotPosicao = {
  'favoravel': 'Favorável',
  'contrario': 'Contrário',
  'atencao': 'Atenção',
  'neutro': 'Neutro',
};

String _rot(Map<String, String> m, String? v) =>
    (v == null || v.isEmpty) ? '—' : (m[v] ?? v);

String rotuloRelacao(String? v) => _rot(_rotRelacao, v);
String rotuloOrigem(String? v) => _rot(_rotOrigem, v);
String rotuloSituacaoGrupo(String? v) => _rot(_rotSituacao, v);
String rotuloResultadoVotacao(String? v) => _rot(_rotResultado, v);
String rotuloVoto(String? v) => _rot(_rotVoto, v ?? 'nao_informado');
String rotuloTipoAlerta(String? v) => _rot(_rotAlerta, v);
String rotuloTipoSessao(String? v) => _rot(_rotTipoSessao, v);
String rotuloStatusBriefing(String? v) => _rot(_rotStatusBriefing, v);
String rotuloPosicaoBriefing(String? v) => _rot(_rotPosicao, v);

Tom tomSituacao(String? v) => switch (v) {
  'tramitando' => Tom.info,
  'aprovada' || 'transformada_norma' => Tom.sucesso,
  'rejeitada' || 'arquivada' => Tom.perigo,
  'retirada' => Tom.neutro,
  _ => Tom.aviso,
};

Tom tomRelacao(String? v) => switch (v) {
  'autor' => Tom.azul,
  'coautor' => Tom.info,
  'relator' => Tom.violeta,
  _ => Tom.aviso,
};

Tom tomOrigem(String? v) => switch (v) {
  'sync' => Tom.info,
  'link' => Tom.violeta,
  'projeto_lei' => Tom.sucesso,
  _ => Tom.neutro,
};

Tom tomResultadoVotacao(String? v) => switch (v) {
  'aprovada' => Tom.sucesso,
  'rejeitada' => Tom.perigo,
  'simbolica' => Tom.info,
  'adiada' => Tom.aviso,
  _ => Tom.neutro,
};

Tom tomVoto(String? v) => switch (v) {
  'sim' => Tom.sucesso,
  'nao' => Tom.perigo,
  'abstencao' => Tom.aviso,
  'obstrucao' => Tom.laranja,
  _ => Tom.neutro,
};

Tom tomAlerta(String? v) => switch (v) {
  'pauta' => Tom.aviso,
  'votacao' => Tom.sucesso,
  'monitorado_proposicao' => Tom.violeta,
  'monitorado_emenda' => Tom.laranja,
  'vinculo_pl' => Tom.azul,
  'sync_erro' => Tom.perigo,
  _ => Tom.info,
};

Tom tomTipoSessao(String? v) => switch (v) {
  'deliberativa' => Tom.sucesso,
  'comissao' => Tom.violeta,
  'solene' => Tom.aviso,
  _ => Tom.neutro,
};

Tom tomStatusBriefing(String? v) => switch (v) {
  'pronto' => Tom.sucesso,
  'erro' => Tom.perigo,
  _ => Tom.aviso,
};

Tom tomPosicaoBriefing(String? v) => switch (v) {
  'favoravel' => Tom.sucesso,
  'contrario' => Tom.perigo,
  'atencao' => Tom.aviso,
  _ => Tom.neutro,
};
