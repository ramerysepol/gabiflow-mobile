// Formatadores puros do módulo Finanças (datas em texto e valor digitado).

/// "2026-11-05" ou ISO com hora -> "05/11/2026". Nulo/invalido -> "-".
String dataBr(String? iso) {
  final d = _dia(iso);
  if (d == null) return '-';
  return '${d.substring(8, 10)}/${d.substring(5, 7)}/${d.substring(0, 4)}';
}

/// "2026-11-05" -> "05/11". Nulo/invalido -> "-".
String dataCurta(String? iso) {
  final d = _dia(iso);
  if (d == null) return '-';
  return '${d.substring(8, 10)}/${d.substring(5, 7)}';
}

String? _dia(String? iso) {
  if (iso == null || iso.length < 10) return null;
  final d = iso.substring(0, 10);
  return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d) ? d : null;
}

/// Data (so dia) em "yyyy-MM-dd", para enviar a API.
String dataIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "yyyy-MM-dd" -> DateTime local (meia-noite). Invalido -> null.
DateTime? lerDia(String? iso) {
  final d = _dia(iso);
  if (d == null) return null;
  return DateTime(
    int.parse(d.substring(0, 4)),
    int.parse(d.substring(5, 7)),
    int.parse(d.substring(8, 10)),
  );
}

/// Dias de [hoje] ate o vencimento (negativo = atrasado). Sem data -> null.
int? diasAteVencimento(String? venc, DateTime hoje) {
  final v = lerDia(venc);
  if (v == null) return null;
  final h = DateTime(hoje.year, hoje.month, hoje.day);
  return v.difference(h).inDays;
}

/// Texto do prazo: "atrasado 3 d", "vence hoje", "5 dias", "sem data".
String textoDias(int? d) {
  if (d == null) return 'sem data';
  if (d < 0) return 'atrasado ${d.abs()} d';
  if (d == 0) return 'vence hoje';
  return '$d dias';
}

/// Digita so numeros e a mascara vira centavos: "12345" -> 123,45.
double? valorDeTexto(String texto) {
  final d = texto.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return null;
  return int.parse(d) / 100;
}

/// Somente digitos.
String soDigitos(String s) => s.replaceAll(RegExp(r'\D'), '');

/// CNPJ (14) ou CPF (11) formatado; outros tamanhos voltam como vieram.
String formatarDocumento(String? doc) {
  final d = soDigitos(doc ?? '');
  if (d.length == 14) {
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/${d.substring(8, 12)}-${d.substring(12)}';
  }
  if (d.length == 11) {
    return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-${d.substring(9)}';
  }
  return doc ?? '';
}

/// "2026-11" -> "2026-11-01" (dia 1), formato aceito pela API.
String competenciaDia1(String c) => c.length == 7 ? '$c-01' : c;

/// Hoje em "yyyy-MM-dd".
String dataHoje() => dataIso(DateTime.now());
