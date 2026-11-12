import 'package:flutter/material.dart';

/// Status do compromisso — mesmos valores e rotulos do painel
/// (`statusOptions` em components/agenda/event-form.tsx).
class AgendaStatus {
  const AgendaStatus(this.valor, this.rotulo, this.cor);

  final String valor;
  final String rotulo;
  final Color cor;
}

const List<AgendaStatus> agendaStatus = [
  AgendaStatus('pending', 'Pendente', Color(0xFFF59E0B)),
  AgendaStatus('confirmed', 'Confirmado', Color(0xFF10B981)),
  AgendaStatus('canceled', 'Cancelado', Color(0xFFEF4444)),
];

const String agendaStatusPadrao = 'pending';

/// Valores antigos gravados pelo app/Google ("agendado", "cancelled"...)
/// ganham rotulo proprio em vez de sumir.
AgendaStatus? agendaStatusDe(String? valor) {
  if (valor == null || valor.trim().isEmpty) return null;
  final v = valor.trim().toLowerCase();
  if (v == 'cancelled') return agendaStatus[2];
  for (final s in agendaStatus) {
    if (s.valor == v) return s;
  }
  final rot = '${v[0].toUpperCase()}${v.substring(1)}';
  return AgendaStatus(v, rot, const Color(0xFF6B7280));
}
