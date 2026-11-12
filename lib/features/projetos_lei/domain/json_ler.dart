import 'dart:convert';

/// Leitura tolerante de JSON vindo da API (colunas jsonb podem chegar como
/// objeto ou como texto). Funcoes puras, sem dependencia de Flutter.

/// Decodifica texto JSON quando necessario; devolve o valor como veio senao.
Object? decodificar(Object? v) {
  if (v is String) {
    final t = v.trim();
    if (t.startsWith('{') || t.startsWith('[')) {
      try {
        return jsonDecode(t);
      } catch (_) {
        return v;
      }
    }
  }
  return v;
}

String? texto(Object? v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

int? inteiro(Object? v) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '');
}

double? decimal(Object? v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '');
}

bool? booleano(Object? v) {
  if (v is bool) return v;
  if (v == null) return null;
  final s = v.toString().toLowerCase();
  if (s == 'true' || s == 't' || s == '1') return true;
  if (s == 'false' || s == 'f' || s == '0') return false;
  return null;
}

Map<String, dynamic>? mapa(Object? v) {
  final d = decodificar(v);
  if (d is Map) return Map<String, dynamic>.from(d);
  return null;
}

List<Map<String, dynamic>> listaMapas(Object? v) {
  final d = decodificar(v);
  if (d is! List) return const [];
  return [
    for (final e in d)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}

List<String> listaTextos(Object? v) {
  final d = decodificar(v);
  if (d is! List) return const [];
  return [
    for (final e in d)
      if (texto(e) != null) texto(e)!,
  ];
}

DateTime? dataApi(Object? v) {
  if (v is! String || v.isEmpty) return null;
  return DateTime.tryParse(v);
}

/// Copia profunda de um mapa JSON (para editar sem mexer no original).
Map<String, dynamic> copiaProfunda(Map<String, dynamic> m) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(m)) as Map);
