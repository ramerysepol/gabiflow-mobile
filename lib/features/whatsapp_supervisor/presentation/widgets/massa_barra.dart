import 'package:flutter/material.dart';

import '../../domain/supervisor_logica.dart';

/// Barra inferior das acoes em massa; mostra quantas conversas estao marcadas.
class MassaBarra extends StatelessWidget {
  const MassaBarra({
    super.key,
    required this.total,
    required this.aoTransferir,
    required this.aoEncerrar,
  });
  final int total;
  final VoidCallback aoTransferir;
  final VoidCallback aoEncerrar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      elevation: 8,
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  plural(total, 'selecionada', 'selecionadas'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: total == 0 ? null : aoTransferir,
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Transferir'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: cs.error),
                onPressed: total == 0 ? null : aoEncerrar,
                icon: const Icon(Icons.close_rounded),
                label: const Text('Encerrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
