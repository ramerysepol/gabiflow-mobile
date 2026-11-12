/// Regras puras da escolha do Acesso rapido: limite, padrao, itens
/// indisponiveis, edicao e leitura tolerante do valor salvo.
library;

import 'dart:convert';

import 'acoes_rapidas_catalogo.dart';
import 'atalhos_modulos.dart';

const limiteAcessoRapido = 6;

/// Padrao de quem nunca configurou: os atalhos fixos de antes.
const idsPadraoAcessoRapido = <String>[
  'atendimento',
  'eleitoral',
  'acao_municipe',
  'acao_demanda',
  'agenda',
];

/// Chave local: uma escolha por gabinete E por usuario.
String chaveAcessoRapido({required String? gabinete, required int usuarioId}) =>
    'acesso_rapido_v1_${(gabinete ?? '').trim().toLowerCase()}_$usuarioId';

/// Le o valor salvo (JSON de lista de textos ou lista ja decodificada).
/// Qualquer coisa invalida = `null` (nunca configurou).
List<String>? lerIdsSalvos(Object? bruto) {
  try {
    final v = bruto is String ? jsonDecode(bruto) : bruto;
    if (v is! List) return null;
    final ids = <String>[];
    for (final e in v) {
      if (e is String && e.isNotEmpty && !ids.contains(e)) ids.add(e);
    }
    return ids;
  } catch (_) {
    return null;
  }
}

String codificarIds(List<String> ids) => jsonEncode(ids);

/// Secoes (com acoes) que o usuario pode abrir.
List<SecaoAtalhos> secoesAcessoRapido({
  required List<String> permissoesDoUsuario,
  required Map<String, bool>? features,
}) => secoesVisiveis(
  permissoesDoUsuario: permissoesDoUsuario,
  features: features,
  catalogo: catalogoAcessoRapido,
);

Map<String, AtalhoModulo> _indice(List<SecaoAtalhos> secoes) => {
  for (final s in secoes)
    for (final a in s.itens) a.id: a,
};

/// Atalhos exibidos, em ordem. [salvos] nulo = padrao. Salvos que deixaram de
/// estar disponiveis somem sem ocupar vaga.
List<AtalhoModulo> atalhosEfetivos(
  List<String>? salvos,
  List<SecaoAtalhos> disponiveis,
) {
  final indice = _indice(disponiveis);
  final ids = salvos ?? idsPadraoAcessoRapido;
  return [
    for (final id in ids)
      if (indice[id] != null) indice[id]!,
  ].take(limiteAcessoRapido).toList();
}

/// Ids que o usuario nao pode abrir agora mas escolheu antes: preservados.
List<String> idsOcultos(List<String>? salvos, List<SecaoAtalhos> disponiveis) {
  final indice = _indice(disponiveis);
  return [
    for (final id in salvos ?? const <String>[])
      if (!indice.containsKey(id)) id,
  ];
}

/// Resultado final a gravar: escolhidos visiveis + ocultos preservados.
List<String> comOcultos(List<String> escolhidos, List<String> ocultos) => [
  ...escolhidos,
  ...ocultos.where((o) => !escolhidos.contains(o)),
];

bool atingiuLimite(List<String> escolhidos) =>
    escolhidos.length >= limiteAcessoRapido;

List<String> adicionarAtalho(List<String> escolhidos, String id) {
  if (escolhidos.contains(id) || atingiuLimite(escolhidos)) return escolhidos;
  return [...escolhidos, id];
}

List<String> removerAtalho(List<String> escolhidos, String id) => [
  for (final e in escolhidos)
    if (e != id) e,
];

/// Semantica do ReorderableListView: [novo] ja vem apos a remocao de [antigo].
List<String> reordenarAtalhos(List<String> escolhidos, int antigo, int novo) {
  if (antigo < 0 || antigo >= escolhidos.length) return escolhidos;
  final r = [...escolhidos];
  final item = r.removeAt(antigo);
  r.insert(novo.clamp(0, r.length), item);
  return r;
}
