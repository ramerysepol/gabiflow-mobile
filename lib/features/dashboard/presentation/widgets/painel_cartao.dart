import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/bloco_painel.dart';

/// Moldura padrao dos blocos do painel: titulo + conteudo.
class PainelCartao extends StatelessWidget {
  const PainelCartao({
    super.key,
    required this.titulo,
    required this.child,
    this.acao,
  });

  final String titulo;
  final Widget child;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Material (e nao DecoratedBox) com cor e borda: o ListTile/InkWell dos
    // blocos precisa de um Material logo acima para o toque aparecer.
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: cs.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      titulo,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (acao != null) acao!,
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Texto de bloco sem registros.
class PainelVazio extends StatelessWidget {
  const PainelVazio(this.mensagem, {super.key});
  final String mensagem;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
    child: Center(
      child: Text(
        mensagem,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}

/// Bloco que falhou no servidor: erro com "Tentar novamente".
class PainelBlocoErro extends StatelessWidget {
  const PainelBlocoErro({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
    child: Row(
      children: [
        Icon(
          Icons.error_outline_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 8),
        const Expanded(child: Text('Não foi possível carregar este bloco')),
        TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
      ],
    ),
  );
}

/// Aplica a regra de `panel.widgets` a um bloco: oculto, erro ou conteudo.
Widget blocoDoPainel<T>({
  required String titulo,
  required bool liberado,
  required T? bloco,
  required VoidCallback onRetry,
  required Widget Function(T bloco) construir,
  Widget? acao,
}) {
  switch (estadoDoBloco(widgetLiberado: liberado, bloco: bloco)) {
    case EstadoBloco.oculto:
      return const SizedBox.shrink();
    case EstadoBloco.erro:
      return PainelCartao(
        titulo: titulo,
        child: PainelBlocoErro(onRetry: onRetry),
      );
    case EstadoBloco.presente:
      return PainelCartao(
        titulo: titulo,
        acao: acao,
        child: construir(bloco as T),
      );
  }
}
