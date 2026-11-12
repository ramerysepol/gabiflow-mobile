import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';

/// Esqueleto de carregamento (lista de cartoes).
class CarregandoLegislativo extends StatelessWidget {
  const CarregandoLegislativo({super.key, this.linhas = 5, this.altura = 84});
  final int linhas;
  final double altura;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    children: [
      for (var i = 0; i < linhas; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ShimmerSkeleton.card(height: altura),
        ),
    ],
  );
}

/// Erro com botao "Tentar de novo".
class ErroLegislativoView extends StatelessWidget {
  const ErroLegislativoView({
    super.key,
    required this.mensagem,
    required this.onTentar,
  });
  final String mensagem;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: cs.onSurfaceVariant),
            const SizedBox(height: 10),
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onTentar,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado vazio compacto (dentro de abas/cartoes) ou de tela.
class VazioLegislativo extends StatelessWidget {
  const VazioLegislativo({
    super.key,
    required this.icone,
    required this.titulo,
    this.descricao,
  });

  final IconData icone;
  final String titulo;
  final String? descricao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 32, color: cs.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (descricao != null) ...[
            const SizedBox(height: 4),
            Text(
              descricao!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// Cartao de secao do painel/detalhe: titulo + acao opcional + conteudo.
class SecaoCartao extends StatelessWidget {
  const SecaoCartao({
    super.key,
    required this.titulo,
    required this.icone,
    required this.child,
    this.acao,
    this.onAcao,
  });

  final String titulo;
  final IconData icone;
  final Widget child;
  final String? acao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, size: 18, color: cs.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (acao != null && onAcao != null)
                  TextButton(
                    onPressed: onAcao,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(acao!),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
