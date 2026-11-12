import '../../../../core/formatacao/moeda.dart';

Map<String, dynamic> mapa(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> listaMapas(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is Map) mapa(e),
      ]
    : const [];

String? textoOuNulo(Object? v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

int? inteiroOuNulo(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double? numeroOuNulo(Object? v) => v == null ? null : numeroDe(v);
