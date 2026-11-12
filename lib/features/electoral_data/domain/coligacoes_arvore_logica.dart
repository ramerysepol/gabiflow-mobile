/// Lógica pura da árvore de coligações (sem Flutter/Riverpod).
library;

import '../data/models/coligacoes_hierarquia_model.dart';

const cargosArvoreSuportados = [
  'prefeito',
  'vereador',
  'deputado_federal',
  'deputado_estadual',
];

/// Eleições municipais ocorrem em anos múltiplos de 4 (2020, 2024, 2028...).
bool anoMunicipal(int ano) => ano % 4 == 0;

bool cargoMunicipal(String cargo) {
  final c = cargo.toLowerCase();
  return c == 'prefeito' || c == 'vereador';
}

/// Cargos oferecidos no seletor: os de /filtros que a árvore suporta,
/// restritos ao tipo da eleição (municipal x estadual/federal).
/// Sem dados de /filtros, usa o conjunto padrão do ano.
List<String> cargosParaArvore(List<String> cargosFiltros, int ano) {
  final municipal = anoMunicipal(ano);
  final padrao = municipal
      ? const ['prefeito', 'vereador']
      : const ['deputado_federal', 'deputado_estadual'];
  final doServidor = cargosArvoreSuportados
      .where((c) => cargosFiltros.map((e) => e.toLowerCase()).contains(c))
      .where((c) => cargoMunicipal(c) == municipal)
      .toList();
  return doServidor.isEmpty ? padrao : doServidor;
}

/// Cargo inicial: o da eleição selecionada se suportado; senão o proporcional
/// padrão do ano.
String cargoInicialArvore(String cargoSelecionado, List<String> disponiveis) {
  final c = cargoSelecionado.toLowerCase();
  if (disponiveis.contains(c)) return c;
  return disponiveis.contains('vereador')
      ? 'vereador'
      : disponiveis.contains('deputado_federal')
      ? 'deputado_federal'
      : disponiveis.first;
}

/// ELEITO / SUPLENTE / NÃO ELEITO (mesma regra do PDF do servidor).
String rotuloStatusCandidato(CandidatoColigacao c) {
  final r = c.resultado.toLowerCase();
  if (c.ehSuplente || r.contains('suplente')) return 'SUPLENTE';
  if (c.foiEleito) return 'ELEITO';
  if (r.contains('eleito') && !r.contains('não') && !r.contains('nao')) {
    return 'ELEITO';
  }
  return 'NÃO ELEITO';
}

int _pesoStatus(CandidatoColigacao c) {
  switch (rotuloStatusCandidato(c)) {
    case 'ELEITO':
      return 0;
    case 'SUPLENTE':
      return 1;
    default:
      return 2;
  }
}

/// Eleitos primeiro, depois suplentes, depois demais; dentro do grupo, mais
/// votados primeiro e nome como desempate.
List<CandidatoColigacao> ordenarCandidatos(List<CandidatoColigacao> lista) {
  final r = [...lista];
  r.sort((a, b) {
    final p = _pesoStatus(a).compareTo(_pesoStatus(b));
    if (p != 0) return p;
    final v = b.votos.compareTo(a.votos);
    if (v != 0) return v;
    return a.nomeExibicao.compareTo(b.nomeExibicao);
  });
  return r;
}

/// Mantém a ordem do servidor, mas a entrada "OUTROS" sempre por último.
List<ColigacaoMajoritariaModel> ordenarColigacoes(
  List<ColigacaoMajoritariaModel> lista,
) {
  return [
    ...lista.where((c) => !c.ehOutros),
    ...lista.where((c) => c.ehOutros),
  ];
}

/// Votos de legenda do maior para o menor.
List<VotoLegendaPartido> ordenarLegenda(List<VotoLegendaPartido> lista) {
  final r = [...lista];
  r.sort((a, b) => b.votos.compareTo(a.votos));
  return r;
}
