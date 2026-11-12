/// Competencia mensal no formato "YYYY-MM" (ex.: "2026-11").
const _meses = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

final _re = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])$');

bool competenciaValida(String? c) => c != null && _re.hasMatch(c);

/// Competencia do mes de [d] (padrao: agora).
String competenciaDe([DateTime? d]) {
  final x = d ?? DateTime.now();
  return '${x.year}-${x.month.toString().padLeft(2, '0')}';
}

/// "2026-11" -> "nov/2026". Valor invalido volta como veio.
String rotuloCompetencia(String c) {
  final m = _re.firstMatch(c);
  if (m == null) return c;
  return '${_meses[int.parse(m.group(2)!) - 1]}/${m.group(1)}';
}

/// Soma [delta] meses ("2026-01", -1 -> "2025-12"). Invalida volta igual.
String deslocarCompetencia(String c, int delta) {
  final m = _re.firstMatch(c);
  if (m == null) return c;
  final idx = int.parse(m.group(1)!) * 12 + int.parse(m.group(2)!) - 1 + delta;
  return '${idx ~/ 12}-${(idx % 12 + 1).toString().padLeft(2, '0')}';
}

String competenciaAnterior(String c) => deslocarCompetencia(c, -1);
String competenciaProxima(String c) => deslocarCompetencia(c, 1);
