import 'json_ler.dart';

/// Rotulos e vocabulario de Projetos de Lei (espelha
/// app/dashboard/projetos-lei/_components/tipo-proposicao.ts da web).

const Map<String, String> _rotuloTipo = {
  'PL': 'Projeto de Lei',
  'Indicacao': 'Indicação',
  'Requerimento': 'Requerimento',
  'Mocao': 'Moção',
  'Discurso': 'Discurso',
};

String rotuloTipoProposicao(String? tipo) {
  if (tipo == null || tipo.isEmpty) return _rotuloTipo['PL']!;
  return _rotuloTipo[tipo] ?? tipo;
}

/// Proposicao leve = projeto_json sem lista de artigos (Indicacao,
/// Requerimento, Mocao, Discurso).
bool proposicaoLeve(Object? projetoJson) {
  final m = mapa(projetoJson);
  return m == null || m['artigos'] is! List;
}

/// True para PL (ou tipo ausente) — usado no filtro "PL x outras".
bool ehPl(String? tipo) => tipo == null || tipo.isEmpty || tipo == 'PL';

enum TomVisual { neutro, aviso, sucesso, info, perigo, destaque }

class StatusProjeto {
  const StatusProjeto(this.valor, this.rotulo, this.tom);
  final String valor;
  final String rotulo;
  final TomVisual tom;
}

const List<StatusProjeto> statusProjetos = [
  StatusProjeto('rascunho', 'Rascunho', TomVisual.neutro),
  StatusProjeto('revisao', 'Em revisão', TomVisual.aviso),
  StatusProjeto('aprovado', 'Aprovado', TomVisual.sucesso),
  StatusProjeto('protocolado', 'Protocolado', TomVisual.info),
  StatusProjeto('arquivado', 'Arquivado', TomVisual.neutro),
  StatusProjeto('rejeitado', 'Rejeitado', TomVisual.perigo),
];

StatusProjeto statusDe(String? valor) => statusProjetos.firstWhere(
  (s) => s.valor == valor,
  orElse: () => statusProjetos.first,
);

class RecomendacaoIa {
  const RecomendacaoIa(this.rotulo, this.tom);
  final String rotulo;
  final TomVisual tom;
}

RecomendacaoIa? recomendacaoDe(String? valor) {
  switch (valor) {
    case 'aprovar':
      return const RecomendacaoIa('Recomendado', TomVisual.sucesso);
    case 'aprovar_com_ressalvas':
      return const RecomendacaoIa('Aprovar com ressalvas', TomVisual.aviso);
    case 'revisar':
      return const RecomendacaoIa('Revisar antes', TomVisual.aviso);
    case 'rejeitar':
      return const RecomendacaoIa('Não recomendado', TomVisual.perigo);
  }
  return null;
}

/// Esferas e cargos aceitos pela API de geracao.
const List<String> esferasProjeto = ['municipal', 'estadual', 'federal'];

String rotuloEsfera(String e) =>
    e.isEmpty ? e : e[0].toUpperCase() + e.substring(1);

const Map<String, String> cargoPorEsfera = {
  'municipal': 'vereador',
  'estadual': 'deputado_estadual',
  'federal': 'deputado_federal',
};

const Map<String, String> rotuloCargo = {
  'vereador': 'Vereador',
  'deputado_estadual': 'Deputado Estadual',
  'deputado_federal': 'Deputado Federal',
  'senador': 'Senador',
};

/// Filtro de tipo aplicado no cliente (a API so filtra por status).
enum FiltroTipoProjeto { todos, pl, outras }

bool passaFiltroTipo(FiltroTipoProjeto f, String? tipo) {
  switch (f) {
    case FiltroTipoProjeto.todos:
      return true;
    case FiltroTipoProjeto.pl:
      return ehPl(tipo);
    case FiltroTipoProjeto.outras:
      return !ehPl(tipo);
  }
}
