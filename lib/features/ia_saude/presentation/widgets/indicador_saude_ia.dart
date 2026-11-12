import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/modo_alerta.dart';
import '../../domain/textos_saude.dart';
import '../providers/saude_ia_provider.dart';
import 'cores_alerta_ia.dart';
import 'detalhes_saude_sheet.dart';

/// Ícone pequeno com ponto, permanente na barra do topo enquanto houver
/// alerta (mesmo com a faixa adiada). Não pode ser dispensado.
class IndicadorSaudeIa extends ConsumerWidget {
  const IndicadorSaudeIa({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saude = ref.watch(saudeIaProvider).saude;
    if (modoDoAlerta(saude) == ModoAlertaIa.nenhum) {
      return const SizedBox.shrink();
    }
    final pior = saude.completa ? piorDosAlertas(saude.alertas) : saude.pior;
    final cor = corAlertaIa(context, pior);
    return IconButton(
      key: const ValueKey('indicador_saude_ia'),
      tooltip: 'Problema com a IA',
      onPressed: () => abrirDetalhesSaudeIa(context),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white.withValues(alpha: 0.9),
          ),
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: cor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
