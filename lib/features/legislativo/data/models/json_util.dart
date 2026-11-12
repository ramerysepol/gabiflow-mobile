// Leitura tolerante de JSON (strict-casts ligado): nunca lanca por tipo errado.

import '../../../../core/formatacao/data_hora.dart';

Map<String, dynamic> mapa(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> listaMapas(Object? v) =>
    v is List ? v.whereType<Map<dynamic, dynamic>>().map(mapa).toList() : [];

int inteiro(Object? v, [int padrao = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? padrao;
  return padrao;
}

int? inteiroOuNulo(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double decimal(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

String? texto(Object? v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

String textoOu(Object? v, [String padrao = '']) => texto(v) ?? padrao;

bool booleano(Object? v) => v == true || v == 1 || v == 'true';

DateTime? dataJson(Object? v) => lerData(v);

List<String> listaTexto(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];
