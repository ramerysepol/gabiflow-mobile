// Leitura tolerante do JSON da API de Emendas (NUMERIC chega como texto).

import '../../../../core/formatacao/moeda.dart';

String txt(dynamic v) => v?.toString() ?? '';

String? txtN(dynamic v) {
  final t = v?.toString().trim();
  return (t == null || t.isEmpty) ? null : t;
}

double numD(dynamic v) => numeroDe(v);

int inteiro(dynamic v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

int? inteiroN(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse('$v');
}

bool booleano(dynamic v) => v == true || v == 'true' || v == 1;

Map<String, dynamic>? mapaN(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

List<Map<String, dynamic>> listaMapas(dynamic v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

List<String> listaTextos(dynamic v) =>
    v is List ? [for (final e in v) e.toString()] : const [];
