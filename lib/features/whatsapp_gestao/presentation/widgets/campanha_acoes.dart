import 'package:flutter/material.dart';

import '../../domain/campanha_logica.dart';
import 'seletor_data_hora.dart';

/// Botoes de acao da campanha conforme o status (mesmas regras da web).
class CampanhaAcoes extends StatelessWidget {
  const CampanhaAcoes({
    super.key,
    required this.status,
    required this.ocupado,
    required this.onPausar,
    required this.onRetomar,
    required this.onReagendar,
    required this.onCancelar,
  });
  final String status;
  final bool ocupado;
  final VoidCallback onPausar;
  final VoidCallback onRetomar;
  final ValueChanged<DateTime> onReagendar;
  final VoidCallback onCancelar;

  Future<void> _confirmarCancelar(BuildContext context) async {
    final emAndamento = campanhaEmAndamento(status);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar campanha?'),
        content: Text(
          emAndamento
              ? 'Os envios restantes serão interrompidos. Quem já recebeu não é desfeito. A ação é definitiva.'
              : 'O disparo NÃO será realizado. A ação é definitiva.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancelar campanha'),
          ),
        ],
      ),
    );
    if (ok == true) onCancelar();
  }

  @override
  Widget build(BuildContext context) {
    final botoes = <Widget>[
      if (podePausarCampanha(status))
        OutlinedButton.icon(
          onPressed: ocupado ? null : onPausar,
          icon: const Icon(Icons.pause_rounded),
          label: const Text('Pausar'),
        ),
      if (podeRetomarCampanha(status))
        OutlinedButton.icon(
          onPressed: ocupado ? null : onRetomar,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Retomar'),
        ),
      if (podeReagendarCampanha(status))
        OutlinedButton.icon(
          onPressed: ocupado
              ? null
              : () async {
                  final q = await escolherDataHora(context);
                  if (q == null) return;
                  if (!q.isAfter(DateTime.now())) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('A data deve ser no futuro'),
                        ),
                      );
                    }
                    return;
                  }
                  onReagendar(q);
                },
          icon: const Icon(Icons.event_repeat_rounded),
          label: const Text('Reagendar'),
        ),
      if (podeCancelarCampanha(status))
        OutlinedButton.icon(
          onPressed: ocupado ? null : () => _confirmarCancelar(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          icon: const Icon(Icons.cancel_outlined),
          label: const Text('Cancelar'),
        ),
    ];
    if (botoes.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 8, runSpacing: 8, children: botoes);
  }
}
