import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';

/// Tela/bloco de erro com "Tentar novamente".
class FinErro extends StatelessWidget {
  const FinErro({super.key, required this.erro, required this.onTentar});
  final Object erro;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 44,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              mensagemErro(erro),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onTentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado vazio simples.
class FinVazio extends StatelessWidget {
  const FinVazio({
    super.key,
    required this.titulo,
    this.descricao,
    this.icone = Icons.receipt_long_outlined,
    this.acao,
  });
  final String titulo;
  final String? descricao;
  final IconData icone;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: cs.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(titulo, style: tt.titleMedium, textAlign: TextAlign.center),
            if (descricao != null) ...[
              const SizedBox(height: 6),
              Text(
                descricao!,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
            if (acao != null) ...[const SizedBox(height: 16), acao!],
          ],
        ),
      ),
    );
  }
}

/// Placeholder de carregamento em blocos.
class FinCarregando extends StatelessWidget {
  const FinCarregando({super.key, this.blocos = 3, this.altura = 120});
  final int blocos;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var i = 0; i < blocos; i++)
          Container(
            height: altura,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
      ],
    );
  }
}

/// Cartao padrao do modulo.
class FinCartao extends StatelessWidget {
  const FinCartao({
    super.key,
    required this.child,
    this.padding = 14,
    this.onTap,
  });
  final Widget child;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

void avisar(BuildContext context, String texto, {bool erro = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: erro ? Theme.of(context).colorScheme.error : null,
      ),
    );
}
