import 'package:flutter/material.dart';

import '../../../core/theme/modo_tema_provider.dart' show textoDeModo;
import '../../../core/theme/preferencias_aparencia.dart';

/// Tema de cor oferecido na web (settings/appearance) — id + hex.
class TemaCor {
  const TemaCor(this.id, this.nome, this.hex);
  final String id;
  final String nome;
  final String hex;

  Color get cor => Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

const List<TemaCor> temasDeCor = [
  TemaCor('blue', 'Azul', '#3B82F6'),
  TemaCor('emerald', 'Esmeralda', '#10B981'),
  TemaCor('violet', 'Violeta', '#8B5CF6'),
  TemaCor('rose', 'Rosa', '#F43F5E'),
  TemaCor('amber', 'Âmbar', '#F59E0B'),
  TemaCor('cyan', 'Ciano', '#06B6D4'),
  TemaCor('orange', 'Laranja', '#F97316'),
  TemaCor('slate', 'Grafite', '#64748B'),
];

/// Tema de cor pelo id; null se desconhecido.
TemaCor? temaPorId(String? id) {
  for (final t in temasDeCor) {
    if (t.id == id) return t;
  }
  return null;
}

/// Tema de cor que corresponde ao hex (sem diferenciar maiúsculas).
TemaCor? temaPorHex(String? hex) {
  if (hex == null) return null;
  for (final t in temasDeCor) {
    if (t.hex.toLowerCase() == hex.trim().toLowerCase()) return t;
  }
  return null;
}

/// Corpo do PUT /api/settings/appearance — envia id e cor juntos (contrato)
/// e só os campos alterados (o servidor faz merge).
Map<String, dynamic> corpoAparencia({
  ThemeMode? modo,
  TemaCor? tema,
  DensidadeApp? densidade,
  RaioApp? raio,
  FonteApp? fonte,
}) {
  final a = <String, dynamic>{};
  if (modo != null) a['displayMode'] = textoDeModo(modo);
  if (tema != null) {
    a['colorThemeId'] = tema.id;
    a['primaryColor'] = tema.hex;
  }
  if (densidade != null) a['density'] = densidade.valor;
  if (raio != null) a['radius'] = raio.valor;
  if (fonte != null) a['fontSize'] = fonte.valor;
  return {'appearance': a};
}
