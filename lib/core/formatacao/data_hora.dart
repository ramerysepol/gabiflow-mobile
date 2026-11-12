String _d2(int n) => n.toString().padLeft(2, '0');

/// "dd/MM/yyyy". Nulo vira "-".
String formatarData(DateTime? d) {
  if (d == null) return '-';
  return '${_d2(d.day)}/${_d2(d.month)}/${d.year}';
}

/// "dd/MM/yyyy HH:mm" (no fuso local).
String formatarDataHora(DateTime? d) {
  if (d == null) return '-';
  final l = d.toLocal();
  return '${formatarData(l)} ${_d2(l.hour)}:${_d2(l.minute)}';
}

/// Le data da API ("2026-11-05", ISO com hora ou nulo). Data pura nao sofre
/// conversao de fuso, para nao andar um dia.
DateTime? lerData(Object? v) {
  if (v is DateTime) return v;
  if (v is! String || v.isEmpty) return null;
  return DateTime.tryParse(v);
}
