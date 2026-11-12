/// Converte os filtros da lista nos parâmetros da API
/// (GET /api/mobile/constituents). Lógica pura, coberta por teste.
library;

import 'dart:convert';

import '../data/models/constituent_filters.dart';
import 'filtro_avancado.dart';

/// "5/3", "05/03" ou "0503" viram "05/03". Nulo se não for um dia/mês válido.
String? normalizarDiaMes(String? entrada) {
  if (entrada == null) return null;
  final t = entrada.trim();
  if (t.isEmpty) return null;
  final m =
      RegExp(r'^(\d{1,2})\s*/\s*(\d{1,2})$').firstMatch(t) ??
      RegExp(r'^(\d{2})(\d{2})$').firstMatch(t);
  if (m == null) return null;
  final dia = int.parse(m.group(1)!);
  final mes = int.parse(m.group(2)!);
  if (mes < 1 || mes > 12 || dia < 1) return null;
  // Fevereiro aceita 29 (ano bissexto).
  const maximo = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (dia > maximo[mes - 1]) return null;
  return '${dia.toString().padLeft(2, '0')}/${mes.toString().padLeft(2, '0')}';
}

Map<String, dynamic> parametrosDaLista({
  required ConstituentFilters filtros,
  String? busca,
  int page = 1,
  int limit = 20,
}) {
  final f = filtros;
  final p = <String, dynamic>{
    'page': page,
    'limit': limit,
    if (busca != null && busca.trim().isNotEmpty) 'search': busca.trim(),
    if (f.cidade != null) 'city': f.cidade,
    if (f.estado != null) 'state': f.estado,
    if (f.bairro != null) 'bairro': f.bairro,
    if (f.nivelApoio != null) 'supportLevel': f.nivelApoio,
    if (f.voluntarios) 'isVolunteer': 'true',
    if (f.apenasCelularValido) 'onlyValidMobile': 'true',
    if (f.representanteId != null) 'representanteId': f.representanteId,
    if (f.tags.isNotEmpty) 'tags': f.tags.join(','),
    if (f.whatsappBloqueado != null)
      'whatsappBloqueado': f.whatsappBloqueado! ? 'true' : 'false',
    if (f.aniversariantes != null) 'aniversariantes': f.aniversariantes,
  };

  if (f.modoAniversario == ModoAniversario.dia &&
      normalizarDiaMes(f.aniversarioDia) != null) {
    p['birthdayType'] = 'single';
    p['birthdayDate'] = normalizarDiaMes(f.aniversarioDia);
  } else if (f.modoAniversario == ModoAniversario.intervalo) {
    final de = normalizarDiaMes(f.aniversarioDe);
    final ate = normalizarDiaMes(f.aniversarioAte);
    if (de != null && ate != null) {
      p['birthdayType'] = 'range';
      p['birthdayStartDate'] = de;
      p['birthdayEndDate'] = ate;
    }
  }

  final avancados = montarFiltrosJson(f.avancados);
  if (avancados.isNotEmpty) p['advancedFilters'] = jsonEncode(avancados);
  if (f.linhaSorteio != null && f.linhaSorteio! > 0) {
    p['lotteryLine'] = f.linhaSorteio;
  }

  if (f.ordenarPor != null) {
    p['sortBy'] = f.ordenarPor;
    p['sortOrder'] = f.ordemDescendente ? 'desc' : 'asc';
  }
  return p;
}
