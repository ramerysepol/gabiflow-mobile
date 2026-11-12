import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/supervisor_logica.dart';

Color corDoTom(BuildContext context, Tom tom) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  return switch (tom) {
    Tom.positivo => escuro ? AppColors.successDark : AppColors.successLight,
    Tom.bom => escuro ? const Color(0xFF86EFAC) : const Color(0xFF22C55E),
    Tom.neutro => escuro ? AppColors.warningDark : AppColors.warningLight,
    Tom.ruim => const Color(0xFFF97316),
    Tom.critico => escuro ? AppColors.dangerDark : AppColors.dangerLight,
    Tom.indefinido => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}

Color corPerigo(BuildContext c) => corDoTom(c, Tom.critico);
Color corAviso(BuildContext c) => corDoTom(c, Tom.neutro);
Color corSucesso(BuildContext c) => corDoTom(c, Tom.positivo);

/// Etiqueta pequena colorida (status, sentimento, SLA...).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, this.cor, {super.key});
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      texto,
      style: TextStyle(color: cor, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

Color corStatus(BuildContext c, String status) => switch (status) {
  'waiting' => corAviso(c),
  'active' => Theme.of(c).colorScheme.primary,
  _ => Theme.of(c).colorScheme.onSurfaceVariant,
};
