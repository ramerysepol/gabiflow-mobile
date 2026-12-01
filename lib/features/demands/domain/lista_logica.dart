// Textos do cartão da lista de demandas (lógica pura).

import '../data/models/demanda_model.dart';

/// "Maria Souza · Engenho Velho" (sem bairro: só o nome; sem munícipe: null).
String? linhaMunicipe(DemandaResumo d) {
  final m = d.municipe;
  if (m == null || m.nome.trim().isEmpty) return null;
  final bairro = (m.bairro ?? '').trim();
  return bairro.isEmpty ? m.nome : '${m.nome} · $bairro';
}

/// Uma linha do pedido, sem quebras, ou null se o servidor não mandou o texto.
String? linhaPedido(DemandaResumo d) {
  final t = (d.trechoPedido ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.isEmpty ? null : t;
}

/// Primeiro nome do responsável; null sem responsável.
String? responsavelCurto(DemandaResumo d) {
  final n = (d.responsavel?.nome ?? '').trim();
  return n.isEmpty ? null : n.split(' ').first;
}

/// Prioridades que merecem destaque no cartão (as demais ficam no detalhe).
bool prioridadeEmDestaque(String prioridade) =>
    prioridade == 'alta' || prioridade == 'urgente';
