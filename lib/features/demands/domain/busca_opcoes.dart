/// Busca local para seletores de opções (órgãos, especialidades, responsáveis):
/// sem acento/caixa, por nome E sigla, multi-palavra (todas precisam casar),
/// ranqueada (exato > começa com > início de palavra > substring) e com
/// trechos para realce. Porte fiel de lib/demandas-ui/busca-opcoes.ts (web).
library;

class CamposBusca {
  final String nome;
  final String? sigla;
  const CamposBusca(this.nome, [this.sigla]);
}

/// Trecho [início, fim) em índices de code points do texto original.
typedef Trecho = (int, int);

class ResultadoBusca<T> {
  final T item;

  /// 4 = exato, 3 = começa com, 2 = início de palavra, 1 = substring.
  final int pontuacao;
  final List<Trecho> trechosNome;
  final List<Trecho> trechosSigla;
  const ResultadoBusca(
    this.item,
    this.pontuacao,
    this.trechosNome,
    this.trechosSigla,
  );
}

class Segmento {
  final String texto;
  final bool destaque;
  const Segmento(this.texto, this.destaque);

  @override
  bool operator ==(Object other) =>
      other is Segmento && other.texto == texto && other.destaque == destaque;

  @override
  int get hashCode => Object.hash(texto, destaque);

  @override
  String toString() => 'Segmento($texto, $destaque)';
}

const _gruposAcento = {
  'a': 'àáâãäåāăą',
  'c': 'çćĉċč',
  'd': 'ďđ',
  'e': 'èéêëēĕėęě',
  'g': 'ĝğġģ',
  'h': 'ĥħ',
  'i': 'ìíîïĩīĭįı',
  'j': 'ĵ',
  'k': 'ķ',
  'l': 'ĺļľł',
  'n': 'ñńņň',
  'o': 'òóôõöøōŏő',
  'r': 'ŕŗř',
  's': 'śŝşš',
  't': 'ţťŧ',
  'u': 'ùúûüũūŭůűų',
  'w': 'ŵ',
  'y': 'ýÿŷ',
  'z': 'źżž',
};

final Map<int, String> _mapaAcentos = {
  for (final e in _gruposAcento.entries)
    for (final r in e.value.runes) r: e.key,
};

/// Normaliza preservando 1 caractere por code point (índices alinhados ao original).
List<String> _normalizarPorCaractere(String texto) {
  return texto.runes.map((r) {
    final c = String.fromCharCode(r).toLowerCase();
    if (c.isEmpty) return ' ';
    final primeiro = c.runes.first;
    final base = _mapaAcentos[primeiro] ?? String.fromCharCode(primeiro);
    return base;
  }).toList();
}

String normalizarTexto(String texto) => _normalizarPorCaractere(
  texto,
).join().replaceAll(RegExp(r'\s+'), ' ').trim();

List<String> palavrasDoTermo(String termo) =>
    normalizarTexto(termo).split(' ').where((p) => p.isNotEmpty).toList();

final _alfaNum = RegExp(r'[a-z0-9]');

bool _limiteDePalavra(List<String> chars, int i) =>
    i == 0 || !_alfaNum.hasMatch(chars[i - 1]);

({List<Trecho> trechos, int classe}) _ocorrencias(
  List<String> chars,
  String palavra,
) {
  final texto = chars.join();
  final trechos = <Trecho>[];
  var classe = 0;
  var pos = texto.indexOf(palavra);
  while (pos != -1) {
    trechos.add((pos, pos + palavra.runes.length));
    final c = pos == 0 ? 3 : (_limiteDePalavra(chars, pos) ? 2 : 1);
    if (c > classe) classe = c;
    pos = texto.indexOf(palavra, pos + 1);
  }
  return (trechos: trechos, classe: classe);
}

List<Trecho> _mesclar(List<Trecho> trechos) {
  final ordenados = [...trechos]..sort((a, b) => a.$1.compareTo(b.$1));
  final saida = <Trecho>[];
  for (final t in ordenados) {
    if (saida.isNotEmpty && t.$1 <= saida.last.$2) {
      final u = saida.removeLast();
      saida.add((u.$1, t.$2 > u.$2 ? t.$2 : u.$2));
    } else {
      saida.add(t);
    }
  }
  return saida;
}

ResultadoBusca<T>? _avaliar<T>(
  T item,
  CamposBusca campos,
  String termo,
  List<String> palavras,
) {
  final nomeChars = _normalizarPorCaractere(campos.nome);
  final siglaChars = campos.sigla != null
      ? _normalizarPorCaractere(campos.sigla!)
      : <String>[];
  final nome = nomeChars.join().trim();
  final sigla = siglaChars.join().trim();

  final trechosNome = <Trecho>[];
  final trechosSigla = <Trecho>[];
  var menorClasse = 4;

  for (final p in palavras) {
    final n = _ocorrencias(nomeChars, p);
    final s = sigla.isNotEmpty
        ? _ocorrencias(siglaChars, p)
        : (trechos: <Trecho>[], classe: 0);
    final classe = n.classe > s.classe ? n.classe : s.classe;
    if (classe == 0) return null;
    trechosNome.addAll(n.trechos);
    trechosSigla.addAll(s.trechos);
    if (classe < menorClasse) menorClasse = classe;
  }

  var pontuacao = menorClasse < 2 ? menorClasse : 2;
  if (nome == termo || sigla == termo) {
    pontuacao = 4;
  } else if (nome.startsWith(termo) ||
      (sigla.isNotEmpty && sigla.startsWith(termo))) {
    pontuacao = 3;
  } else if (menorClasse == 3) {
    pontuacao = 2; // cada palavra começa alguma palavra, mas não o texto todo
  }
  return ResultadoBusca(
    item,
    pontuacao,
    _mesclar(trechosNome),
    _mesclar(trechosSigla),
  );
}

int _compararNomes(String a, String b) {
  final c = normalizarTexto(a).compareTo(normalizarTexto(b));
  return c != 0 ? c : a.compareTo(b);
}

/// Filtra e ranqueia [itens] pelo [termo]. Com termo vazio devolve TODOS os
/// itens em ordem alfabética (sem trechos). [limite] só corta se informado:
/// por padrão nenhum resultado fica de fora (corte silencioso escondia opções).
List<ResultadoBusca<T>> buscarOpcoes<T>(
  List<T> itens,
  String termo,
  CamposBusca Function(T item) campos, {
  int? limite,
}) {
  final termoNorm = normalizarTexto(termo);
  final palavras = termoNorm.split(' ').where((p) => p.isNotEmpty).toList();
  int comparar(T a, T b) => _compararNomes(campos(a).nome, campos(b).nome);

  if (palavras.isEmpty) {
    final ordenados = [...itens]..sort(comparar);
    return (limite == null ? ordenados : ordenados.take(limite))
        .map((i) => ResultadoBusca<T>(i, 0, const [], const []))
        .toList();
  }

  final resultados = <ResultadoBusca<T>>[];
  for (final item in itens) {
    final r = _avaliar(item, campos(item), termoNorm, palavras);
    if (r != null) resultados.add(r);
  }
  resultados.sort((a, b) {
    if (b.pontuacao != a.pontuacao) return b.pontuacao - a.pontuacao;
    final sa = a.trechosSigla.isNotEmpty ? 1 : 0;
    final sb = b.trechosSigla.isNotEmpty ? 1 : 0;
    if (sb != sa) return sb - sa;
    return comparar(a.item, b.item);
  });
  return limite == null ? resultados : resultados.take(limite).toList();
}

/// Lista sem busca: primeiro os itens de [topo] (recém-cadastrados, na ordem
/// recebida, só os que ainda existem em [itens]) e depois TODOS os demais em
/// ordem alfabética. [chave] identifica o item (padrão: o próprio item).
({List<T> itens, int qtdTopo}) listarComTopo<T>(
  List<T> itens,
  CamposBusca Function(T item) campos, {
  List<T> topo = const [],
  Object Function(T item)? chave,
}) {
  Object k(T i) => chave != null ? chave(i) : (i as Object);
  final existentes = {for (final i in itens) k(i): i};
  final noTopo = <Object, T>{};
  for (final t in topo) {
    final kt = k(t);
    if (existentes.containsKey(kt) && !noTopo.containsKey(kt)) {
      noTopo[kt] = existentes[kt] as T;
    }
  }
  final demais = buscarOpcoes<T>(
    itens.where((i) => !noTopo.containsKey(k(i))).toList(),
    '',
    campos,
  ).map((r) => r.item);
  return (itens: [...noTopo.values, ...demais], qtdTopo: noTopo.length);
}

/// Lista sem busca em três grupos, sem repetir item e sem cortar nenhum:
/// "cadastradas agora" (ordem recebida), "recentes" (ordem de uso) e todos os
/// demais em ordem alfabética. Chaves que não existem mais são ignoradas.
({List<T> novas, List<T> recentes, List<T> demais}) agruparSemBusca<T>(
  List<T> itens,
  CamposBusca Function(T item) campos,
  String Function(T item) chave, {
  List<String> chavesNovas = const [],
  List<String> chavesRecentes = const [],
}) {
  final porChave = {for (final i in itens) chave(i): i};
  final usadas = <String>{};
  List<T> pegar(List<String> chaves) => [
    for (final c in chaves)
      if (porChave.containsKey(c) && usadas.add(c)) porChave[c] as T,
  ];
  final novas = pegar(chavesNovas);
  final recentes = pegar(chavesRecentes);
  final demais = buscarOpcoes<T>(
    itens.where((i) => !usadas.contains(chave(i))).toList(),
    '',
    campos,
  ).map((r) => r.item).toList();
  return (novas: novas, recentes: recentes, demais: demais);
}

/// Existe item cujo nome ou sigla é exatamente o termo (sem acento/caixa)?
T? existeExato<T>(
  List<T> itens,
  String termo,
  CamposBusca Function(T item) campos,
) {
  final t = normalizarTexto(termo);
  if (t.isEmpty) return null;
  for (final i in itens) {
    final c = campos(i);
    if (normalizarTexto(c.nome) == t ||
        (c.sigla != null && normalizarTexto(c.sigla!) == t)) {
      return i;
    }
  }
  return null;
}

/// Quebra o texto em segmentos destacados/não destacados (trechos em code points).
List<Segmento> segmentar(String texto, List<Trecho> trechos) {
  if (trechos.isEmpty) return [Segmento(texto, false)];
  final chars = texto.runes.toList();
  String fatia(int a, int b) => String.fromCharCodes(chars.sublist(a, b));
  final saida = <Segmento>[];
  var cursor = 0;
  for (final (ini, fim) in _mesclar(trechos)) {
    if (ini > cursor) saida.add(Segmento(fatia(cursor, ini), false));
    saida.add(Segmento(fatia(ini, fim), true));
    cursor = fim;
  }
  if (cursor < chars.length) {
    saida.add(Segmento(fatia(cursor, chars.length), false));
  }
  return saida.where((s) => s.texto.isNotEmpty).toList();
}
