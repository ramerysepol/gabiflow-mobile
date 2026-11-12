/// Lógica pura das opções dos seletores: permissão de edição, atualização
/// local da lista após cadastrar/renomear/desativar e busca no catálogo.
library;

import '../data/models/demanda_extras.dart';
import '../data/models/demanda_model.dart';
import '../data/models/opcao_cadastro_model.dart';

/// Quem só tem `demands:create` cadastra, mas não renomeia nem desativa:
/// a API exige `demands:edit` OU `settings:edit` (mesma regra da web).
const permissoesEditarCadastros = ['demands:edit', 'settings:edit'];

bool podeEditarCadastros(List<String> permissoes) =>
    permissoes.contains('*') ||
    permissoesEditarCadastros.any(permissoes.contains);

/// Só dá para editar especialidade se o servidor enviou o catálogo (com id).
bool edicaoEspecialidadeDisponivel(DemandaOpcoes? o) =>
    o?.especialidadesCatalogo != null;

/// Id da especialidade no catálogo; nulo = texto livre legado (ou servidor antigo).
String? idNoCatalogo(List<EspecialidadeCatalogo>? catalogo, String nome) {
  for (final e in catalogo ?? const <EspecialidadeCatalogo>[]) {
    if (e.nome == nome) return e.id;
  }
  return null;
}

int _porNome(String a, String b) {
  final c = a.toLowerCase().compareTo(b.toLowerCase());
  return c != 0 ? c : a.compareTo(b);
}

List<String> _nomes(Iterable<String> nomes) =>
    ({...nomes}.toList()..sort(_porNome));

List<EspecialidadeCatalogo>? _catalogoCom(
  List<EspecialidadeCatalogo>? catalogo,
  String? id,
  String nome, {
  bool remover = false,
}) {
  if (catalogo == null || id == null) return catalogo;
  final resto = catalogo.where((e) => e.id != id).toList();
  return remover ? resto : [...resto, EspecialidadeCatalogo(id, nome)];
}

/// Especialidade recém-cadastrada entra na lista na hora.
DemandaOpcoes comEspecialidadeNova(DemandaOpcoes o, String? id, String nome) =>
    o.copyWith(
      especialidades: _nomes([...o.especialidades, nome]),
      especialidadesCatalogo: () =>
          _catalogoCom(o.especialidadesCatalogo, id, nome),
    );

DemandaOpcoes comEspecialidadeRenomeada(
  DemandaOpcoes o,
  String id,
  String antigo,
  String nome,
) => o.copyWith(
  especialidades: _nomes(o.especialidades.map((e) => e == antigo ? nome : e)),
  especialidadesCatalogo: () =>
      _catalogoCom(o.especialidadesCatalogo, id, nome),
);

DemandaOpcoes semEspecialidade(DemandaOpcoes o, String id, String nome) =>
    o.copyWith(
      especialidades: o.especialidades.where((e) => e != nome).toList(),
      especialidadesCatalogo: () =>
          _catalogoCom(o.especialidadesCatalogo, id, nome, remover: true),
    );

/// Órgão novo/renomeado: substitui pelo id e mantém a ordem alfabética.
DemandaOpcoes comOrgao(DemandaOpcoes o, DemandaOrgao orgao) => o.copyWith(
  orgaos: [...o.orgaos.where((x) => x.id != orgao.id), orgao]
    ..sort((a, b) => _porNome(a.nome, b.nome)),
);

DemandaOpcoes semOrgao(DemandaOpcoes o, int id) =>
    o.copyWith(orgaos: o.orgaos.where((x) => x.id != id).toList());

DemandaOpcoes comResponsavel(DemandaOpcoes o, DemandaPessoa p) => o.copyWith(
  responsaveis: [...o.responsaveis.where((x) => x.id != p.id), p]
    ..sort((a, b) => _porNome(a.nome, b.nome)),
);

/// Chaves "Cadastradas agora": a mais recente primeiro, sem repetição.
List<String> comNovaNoTopo(List<String> atuais, String chave) => [
  chave,
  ...atuais.where((c) => c != chave),
];

List<String> trocarChave(List<String> atuais, String antiga, String nova) => [
  for (final c in atuais) c == antiga ? nova : c,
];

/// Aviso após renomear; informa as demandas atualizadas quando houver.
/// [frase] já vem no gênero certo ("Especialidade renomeada", "Órgão atualizado").
String mensagemRenomeado(String frase, int demandasAtualizadas) =>
    demandasAtualizadas > 0
    ? '$frase — $demandasAtualizadas demanda(s) atualizada(s)'
    : frase;

/// Texto com espaços repetidos/nas pontas removidos (como a web).
String limparTextoOpcao(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Erro de validação do nome (2 a [max] caracteres) ou nulo se estiver ok.
String? validarNomeOpcao(String v, int max) {
  final n = limparTextoOpcao(v).length;
  return (n < 2 || n > max) ? 'Informe o nome (2 a $max caracteres)' : null;
}

/// Acrescenta a próxima página sem repetir itens (mesmo id) já listados.
List<T> mesclarPagina<T>(
  List<T> atuais,
  List<T> pagina,
  Object Function(T) id,
) {
  final vistos = {for (final i in atuais) id(i)};
  return [
    ...atuais,
    for (final i in pagina)
      if (vistos.add(id(i))) i,
  ];
}
