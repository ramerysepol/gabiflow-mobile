import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/vocabulario.dart';
import 'fin_cores.dart';

/// Chip arredondado de tom suave.
class FinChip extends StatelessWidget {
  const FinChip(
    this.rotulo,
    this.cor, {
    super.key,
    this.icone,
    this.ponto = false,
  });

  final String rotulo;
  final Color cor;
  final IconData? icone;
  final bool ponto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ponto) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
        ],
        if (icone != null) ...[
          Icon(icone, size: 12, color: cor),
          const SizedBox(width: 3),
        ],
        Text(
          rotulo,
          style: TextStyle(
            color: cor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class ChipStatus extends StatelessWidget {
  const ChipStatus(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) =>
      FinChip(labelStatus[status] ?? status, corStatus(status), ponto: true);
}

class ChipTipo extends StatelessWidget {
  const ChipTipo(this.tipo, {super.key});
  final String tipo;
  @override
  Widget build(BuildContext context) =>
      FinChip(labelTipoLancamento[tipo] ?? tipo, corTipo(tipo));
}

class ChipOrigem extends StatelessWidget {
  const ChipOrigem(this.origem, {super.key});
  final String origem;
  @override
  Widget build(BuildContext context) =>
      FinChip(labelOrigem[origem] ?? origem, corOrigem(origem));
}

class ChipAlerta extends StatelessWidget {
  const ChipAlerta(this.nivel, {super.key});
  final String nivel;
  @override
  Widget build(BuildContext context) =>
      FinChip(labelNivelAlerta[nivel] ?? nivel, corAlerta(nivel), ponto: true);
}

/// Comprovante: anexado (verde) / faltando (ambar) / sem anexo (cinza).
class ChipComprovante extends StatelessWidget {
  const ChipComprovante({super.key, required this.tem, required this.exige});
  final bool tem;
  final bool exige;

  @override
  Widget build(BuildContext context) {
    if (tem) {
      return const FinChip(
        'Comprovante',
        corOk,
        icone: Icons.check_circle_outline,
      );
    }
    if (!exige) return const FinChip('Sem anexo', corNeutra);
    return const FinChip(
      'Faltando',
      corAtencao,
      icone: Icons.warning_amber_rounded,
    );
  }
}
