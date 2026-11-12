/// Capitaliza texto vindo em MAIÚSCULAS: "SUPERIOR COMPLETO" -> "Superior completo".
String capitalizarFrase(String? texto) {
  final t = (texto ?? '').trim();
  if (t.isEmpty) return '';
  final minus = t.toLowerCase();
  return minus[0].toUpperCase() + minus.substring(1);
}

/// Converte "YYYY-MM-DD" (ou ISO completo) em "dd/mm/aaaa". Retorna null se inválido.
String? formatarNascimento(String? iso) {
  if (iso == null) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso.trim());
  if (m == null) return null;
  return '${m.group(3)}/${m.group(2)}/${m.group(1)}';
}
