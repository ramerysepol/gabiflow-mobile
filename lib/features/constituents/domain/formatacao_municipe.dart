/// Formatadores de exibição da ficha e da lista de munícipes.
library;

import '../../../core/formatacao/data_hora.dart';
import '../../../core/formatacao/moeda.dart';

String formatarCpf(String cpf) {
  final d = cpf.replaceAll(RegExp(r'\D'), '');
  if (d.length != 11) return cpf;
  return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-${d.substring(9)}';
}

String formatarTelefone(String fone) {
  final d = fone.replaceAll(RegExp(r'\D'), '');
  if (d.length == 11) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
  }
  if (d.length == 10) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  }
  return fone;
}

String formatarCep(String cep) {
  final d = cep.replaceAll(RegExp(r'\D'), '');
  if (d.length != 8) return cep;
  return '${d.substring(0, 5)}-${d.substring(5)}';
}

/// Data (sem hora) a partir de texto ISO; devolve o próprio texto se ilegível.
String dataDoTexto(String? iso) {
  final dt = lerData(iso);
  return dt == null ? (iso ?? '') : formatarData(dt);
}

/// Renda vinda como decimal em texto ("1500.5") para "R$ 1.500,50".
String rendaFormatada(String? renda) {
  final v = double.tryParse((renda ?? '').replaceAll(',', '.'));
  return v == null ? '' : formatarMoeda(v);
}

/// Idade completa na data [hoje] a partir de "YYYY-MM-DD..." (nulo se ilegível).
int? idadeEm(String? nascimento, DateTime hoje) {
  final n = lerData(nascimento?.split('T').first);
  if (n == null) return null;
  var idade = hoje.year - n.year;
  if (hoje.month < n.month || (hoje.month == n.month && hoje.day < n.day)) {
    idade--;
  }
  return idade < 0 ? null : idade;
}
