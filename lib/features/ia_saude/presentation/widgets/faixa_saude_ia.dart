import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../home/presentation/providers/arrasto_acesso_rapido_controller.dart';
import '../../domain/adiamento_logica.dart';
import '../../domain/modo_alerta.dart';
import '../../domain/situacao_ia.dart';
import '../../domain/textos_saude.dart';
import '../providers/saude_ia_provider.dart';
import 'cores_alerta_ia.dart';
import 'detalhes_saude_sheet.dart';

/// O que a faixa mostra num instante (comparado/congelado durante o arrasto).
class _VisaoFaixa {
  const _VisaoFaixa({
    required this.simples,
    required this.pior,
    required this.titulo,
    required this.detalhe,
  });
  final bool simples;
  final SituacaoIa pior;
  final String titulo;
  final String detalhe;
}

/// Faixa compacta no topo do Início quando há problema com alguma IA.
/// Sem alerta (ou adiada) ocupa ZERO espaço. Enquanto um atalho está sendo
/// arrastado, mantém exatamente o que estava na tela quando o arrasto
/// começou (visível com o mesmo conteúdo, ou ausente) e só aplica o estado
/// novo ao soltar: o conteúdo abaixo nunca se mexe debaixo do dedo.
class FaixaSaudeIa extends ConsumerStatefulWidget {
  const FaixaSaudeIa({super.key});

  @override
  ConsumerState<FaixaSaudeIa> createState() => _EstadoFaixa();
}

class _EstadoFaixa extends ConsumerState<FaixaSaudeIa> {
  _VisaoFaixa? _exibida;

  _VisaoFaixa? _desejada(EstadoSaudeIa estado) {
    final modo = modoDoAlerta(estado.saude);
    if (modo == ModoAlertaIa.nenhum) return null;
    final simples = modo == ModoAlertaIa.simples;
    final alertas = estado.saude.alertas;
    if (!simples && faixaAdiada(estado.adiamento, alertas, DateTime.now())) {
      return null;
    }
    return _VisaoFaixa(
      simples: simples,
      pior: simples ? estado.saude.pior : piorDosAlertas(alertas),
      titulo: simples ? textoUsuarioSemDetalhes : tituloFaixa(alertas),
      detalhe: simples ? '' : detalheFaixa(alertas),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desejada = _desejada(ref.watch(saudeIaProvider));
    final arrasto = ref.read(arrastoAcessoRapidoProvider);
    return ListenableBuilder(
      listenable: arrasto,
      builder: (context, _) {
        if (!arrasto.ativo) _exibida = desejada;
        return _corpo(context, _exibida);
      },
    );
  }

  Widget _corpo(BuildContext context, _VisaoFaixa? v) {
    if (v == null) return const SizedBox.shrink();
    final simples = v.simples;
    final pior = v.pior;
    final titulo = v.titulo;
    final detalhe = v.detalhe;
    final cor = corAlertaIa(context, pior);
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: cor.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: cor.withValues(alpha: 0.55)),
        ),
        child: InkWell(
          key: const ValueKey('faixa_saude_ia'),
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: () => abrirDetalhesSaudeIa(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            child: Row(
              children: [
                Icon(iconeAlertaIa(pior), color: cor),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!simples) ...[
                        const SizedBox(height: 2),
                        Text(
                          detalhe,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: tema.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
