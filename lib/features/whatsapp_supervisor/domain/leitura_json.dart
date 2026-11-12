// Leitura tolerante de JSON do painel do supervisor: o Postgres devolve
// COUNT/ROUND como texto e o servidor mistura snake_case e camelCase.

int inteiro(Object? v, [int padrao = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String)
    return int.tryParse(v) ?? double.tryParse(v)?.round() ?? padrao;
  return padrao;
}

int? inteiroOuNulo(Object? v) {
  if (v == null) return null;
  if (v is String && v.isEmpty) return null;
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round();
  return null;
}

double? decimalOuNulo(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

String? textoOuNulo(Object? v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

bool? booleanoOuNulo(Object? v) {
  if (v is bool) return v;
  if (v is String) return v == 'true' ? true : (v == 'false' ? false : null);
  return null;
}

/// O banco guarda UTC; texto sem fuso e' tratado como UTC (igual a web, que
/// acrescenta "Z"). Devolve horario local.
DateTime? dataUtc(Object? v) {
  if (v is DateTime) return v.toLocal();
  if (v is! String || v.isEmpty) return null;
  final temFuso = v.endsWith('Z') || RegExp(r'[+-]\d\d(:?\d\d)?$').hasMatch(v);
  final d = DateTime.tryParse(temFuso ? v : '${v.replaceFirst(' ', 'T')}Z');
  return d?.toLocal();
}

List<Map<String, dynamic>> listaDeMapas(Object? v) {
  if (v is! List) return const [];
  return [
    for (final e in v)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}
