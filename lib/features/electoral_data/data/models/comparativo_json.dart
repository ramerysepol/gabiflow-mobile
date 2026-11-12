/// Helpers de parsing tolerante usados pelos modelos do comparativo.
int jsonInt(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

Map<String, dynamic> jsonMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// Lista de inteiros; se ausente, usa [fallback] (ex.: [votosA, votosB]).
List<int> jsonIntList(dynamic v, List<int> fallback) =>
    v is List ? v.map(jsonInt).toList() : fallback;
