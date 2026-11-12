/// Gênero e escolaridade: listas e rótulos iguais aos do painel web.
library;

const generosWeb = <({String valor, String rotulo})>[
  (valor: 'male', rotulo: 'Masculino'),
  (valor: 'female', rotulo: 'Feminino'),
  (valor: 'other', rotulo: 'Outro'),
  (valor: 'prefer-not-to-say', rotulo: 'Prefiro não dizer'),
];

/// O banco mistura `male/Male/M/masculino/Masculino...`. Normaliza só para
/// exibição e para escolher a opção do seletor; nunca para gravar.
String? normalizarGenero(String? bruto) {
  final v = bruto?.trim().toLowerCase();
  if (v == null || v.isEmpty) return null;
  switch (v) {
    case 'm':
    case 'male':
    case 'masculino':
    case 'homem':
      return 'male';
    case 'f':
    case 'female':
    case 'feminino':
    case 'mulher':
      return 'female';
    case 'o':
    case 'other':
    case 'outro':
    case 'outros':
      return 'other';
    case 'prefer-not-to-say':
    case 'prefiro não dizer':
    case 'prefiro nao dizer':
      return 'prefer-not-to-say';
  }
  return null;
}

/// Rótulo exibido; valor desconhecido aparece como veio.
String rotuloGenero(String? bruto) {
  final n = normalizarGenero(bruto);
  if (n == null) return bruto?.trim() ?? '';
  return generosWeb.firstWhere((g) => g.valor == n).rotulo;
}

const escolaridadesWeb = <({String valor, String rotulo})>[
  (valor: 'fundamental_incompleto', rotulo: 'Ensino Fundamental Incompleto'),
  (valor: 'fundamental_completo', rotulo: 'Ensino Fundamental Completo'),
  (valor: 'medio_incompleto', rotulo: 'Ensino Médio Incompleto'),
  (valor: 'medio_completo', rotulo: 'Ensino Médio Completo'),
  (valor: 'superior_incompleto', rotulo: 'Ensino Superior Incompleto'),
  (valor: 'superior_completo', rotulo: 'Ensino Superior Completo'),
  (valor: 'pos_graduacao', rotulo: 'Pós-graduação'),
  (valor: 'mestrado', rotulo: 'Mestrado'),
  (valor: 'doutorado', rotulo: 'Doutorado'),
];

/// Rótulo curto da ficha ("Médio Completo"), como no painel.
String rotuloEscolaridade(String? bruto) {
  final v = bruto?.trim();
  if (v == null || v.isEmpty) return '';
  for (final e in escolaridadesWeb) {
    if (e.valor == v) return e.rotulo.replaceFirst('Ensino ', '');
  }
  return v;
}

/// Opções do seletor, preservando um valor gravado fora da lista.
List<({String valor, String rotulo})> opcoesEscolaridadeParaForm(
  String? atual,
) {
  final lista = [...escolaridadesWeb];
  final v = atual?.trim();
  if (v == null || v.isEmpty || lista.any((e) => e.valor == v)) return lista;
  lista.add((valor: v, rotulo: v));
  return lista;
}
