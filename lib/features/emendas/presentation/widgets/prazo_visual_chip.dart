import 'package:flutter/material.dart';

import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

/// Semáforo do prazo: vencido (vermelho), em alerta (âmbar), ok (verde).
class PrazoVisualChip extends StatelessWidget {
  const PrazoVisualChip({super.key, required this.prazo});

  final PrazoEmenda prazo;

  @override
  Widget build(BuildContext context) {
    final v = prazoVisual(
      concluido: prazo.concluido,
      diasRestantes: prazo.diasRestantes,
      alertarDias: prazo.alertarDias,
    );
    final cor = switch (v.cor) {
      SemaforoPrazo.concluido => const Color(0xFF64748B),
      SemaforoPrazo.vencido => const Color(0xFFDC2626),
      SemaforoPrazo.alerta => const Color(0xFFD97706),
      SemaforoPrazo.ok => const Color(0xFF059669),
    };
    return PilulaEmenda(texto: v.texto, cor: cor);
  }
}
