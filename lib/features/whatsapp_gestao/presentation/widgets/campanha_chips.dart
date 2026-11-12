import 'package:flutter/material.dart';

import '../../domain/campanha_logica.dart';

Color corStatusCampanha(String s, ColorScheme cs) => switch (s) {
  'concluida' => const Color(0xFF16A34A),
  'em_andamento' => cs.primary,
  'agendada' => const Color(0xFFD97706),
  'pausada' => const Color(0xFF64748B),
  'cancelada' => cs.error,
  _ => cs.onSurfaceVariant,
};

Color corStatusEnvio(String s, ColorScheme cs) => switch (s) {
  'lido' => const Color(0xFF0284C7),
  'entregue' => const Color(0xFF16A34A),
  'enviado' => cs.primary,
  'erro' => cs.error,
  _ => cs.onSurfaceVariant,
};

class SeloStatus extends StatelessWidget {
  const SeloStatus({super.key, required this.rotulo, required this.cor});
  final String rotulo;
  final Color cor;

  factory SeloStatus.campanha(String status, ColorScheme cs) => SeloStatus(
    rotulo: rotuloStatusCampanha(status),
    cor: corStatusCampanha(status, cs),
  );

  factory SeloStatus.envio(String status, ColorScheme cs) => SeloStatus(
    rotulo: rotuloStatusEnvio(status),
    cor: corStatusEnvio(status, cs),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      rotulo,
      style: TextStyle(color: cor, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}
