import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/vocabulario.dart';

/// Cor do [Tom] no tema atual (mesma familia de cores dos chips da web).
Color corDoTom(BuildContext context, Tom tom) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  return switch (tom) {
    Tom.info => escuro ? AppColors.infoDark : AppColors.infoLight,
    Tom.sucesso => escuro ? AppColors.successDark : AppColors.successLight,
    Tom.perigo => escuro ? AppColors.dangerDark : AppColors.dangerLight,
    Tom.aviso => escuro ? AppColors.warningDark : AppColors.warningLight,
    Tom.neutro => escuro ? AppColors.neutral600Dark : AppColors.neutral600Light,
    Tom.violeta => escuro ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
    Tom.azul => escuro ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
    Tom.laranja => escuro ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
  };
}

/// Chip arredondado de tom suave. [ponto] acrescenta a bolinha da situacao.
class ChipLegislativo extends StatelessWidget {
  const ChipLegislativo(
    this.rotulo,
    this.tom, {
    super.key,
    this.ponto = false,
    this.icone,
  });

  final String rotulo;
  final Tom tom;
  final bool ponto;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final cor = corDoTom(context, tom);
    return Container(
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
          Flexible(
            child: Text(
              rotulo,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChipSituacao extends StatelessWidget {
  const ChipSituacao(this.grupo, {super.key});
  final String grupo;
  @override
  Widget build(BuildContext context) => ChipLegislativo(
    rotuloSituacaoGrupo(grupo),
    tomSituacao(grupo),
    ponto: true,
  );
}

class ChipRelacao extends StatelessWidget {
  const ChipRelacao(this.relacao, {super.key});
  final String relacao;
  @override
  Widget build(BuildContext context) =>
      ChipLegislativo(rotuloRelacao(relacao), tomRelacao(relacao));
}

class ChipOrigem extends StatelessWidget {
  const ChipOrigem(this.origem, {super.key});
  final String origem;
  @override
  Widget build(BuildContext context) =>
      ChipLegislativo(rotuloOrigem(origem), tomOrigem(origem));
}

class ChipTipoSessao extends StatelessWidget {
  const ChipTipoSessao(this.tipo, {super.key});
  final String tipo;
  @override
  Widget build(BuildContext context) =>
      ChipLegislativo(rotuloTipoSessao(tipo), tomTipoSessao(tipo));
}

class ChipStatusBriefing extends StatelessWidget {
  const ChipStatusBriefing(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => ChipLegislativo(
    'Briefing: ${rotuloStatusBriefing(status)}',
    tomStatusBriefing(status),
    icone: Icons.auto_awesome,
  );
}

class ChipPosicaoBriefing extends StatelessWidget {
  const ChipPosicaoBriefing(this.posicao, {super.key});
  final String posicao;
  @override
  Widget build(BuildContext context) => ChipLegislativo(
    rotuloPosicaoBriefing(posicao),
    tomPosicaoBriefing(posicao),
  );
}

class ChipPendenteVinculo extends StatelessWidget {
  const ChipPendenteVinculo({super.key});
  @override
  Widget build(BuildContext context) =>
      const ChipLegislativo('Aguardando fonte', Tom.aviso);
}

class ChipNaPauta extends StatelessWidget {
  const ChipNaPauta({super.key});
  @override
  Widget build(BuildContext context) =>
      const ChipLegislativo('Na pauta', Tom.aviso);
}
