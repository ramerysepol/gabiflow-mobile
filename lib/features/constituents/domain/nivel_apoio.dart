/// Nível de apoio do munícipe.
///
/// O banco guarda o vocabulário da web (`high|medium|low|undecided|opposed`)
/// e `neutro` (vem do cadastro público). Versões antigas do app gravaram
/// `alto|medio|baixo`. Nada disso pode ser perdido: o valor bruto é sempre
/// preservado e só o rótulo é traduzido.
library;

/// Opções oferecidas para escolha (vocabulário e rótulos da web).
const niveisApoioWeb = <({String valor, String rotulo})>[
  (valor: 'high', rotulo: 'Alto Apoio'),
  (valor: 'medium', rotulo: 'Apoio Médio'),
  (valor: 'low', rotulo: 'Baixo Apoio'),
  (valor: 'undecided', rotulo: 'Indeciso'),
  (valor: 'opposed', rotulo: 'Oposição'),
];

/// Faixa de cor do selo, independente do vocabulário gravado.
enum TomApoio { alto, medio, baixo, neutro, oposicao }

const _legados = {
  'alto': 'high',
  'medio': 'medium',
  'médio': 'medium',
  'baixo': 'low',
};

/// Valor no vocabulário da web, quando existe equivalente. `neutro` e
/// valores desconhecidos voltam como estão (em minúsculas).
String? nivelApoioCanonico(String? bruto) {
  final v = bruto?.trim().toLowerCase();
  if (v == null || v.isEmpty) return null;
  return _legados[v] ?? v;
}

/// Rótulo legível para qualquer valor gravado.
String rotuloNivelApoio(String? bruto) {
  final canonico = nivelApoioCanonico(bruto);
  if (canonico == null) return '';
  for (final n in niveisApoioWeb) {
    if (n.valor == canonico) return n.rotulo;
  }
  if (canonico == 'neutro') return 'Neutro';
  return bruto!.trim();
}

TomApoio tomDoNivelApoio(String? bruto) => switch (nivelApoioCanonico(bruto)) {
  'high' => TomApoio.alto,
  'medium' => TomApoio.medio,
  'low' => TomApoio.baixo,
  'opposed' => TomApoio.oposicao,
  _ => TomApoio.neutro,
};

/// Opções do seletor do formulário: as da web mais, se o valor gravado não
/// estiver entre elas (ex.: `neutro`), uma opção extra para exibi-lo sem
/// perdê-lo.
List<({String valor, String rotulo})> opcoesNivelApoioParaForm(String? atual) {
  final lista = [...niveisApoioWeb];
  final v = atual?.trim();
  if (v == null || v.isEmpty) return lista;
  if (lista.any((n) => n.valor == v)) return lista;
  lista.add((valor: v, rotulo: rotuloNivelApoio(v)));
  return lista;
}
