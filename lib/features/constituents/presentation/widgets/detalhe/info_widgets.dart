import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/nivel_apoio.dart';

class TituloSecaoFicha extends StatelessWidget {
  const TituloSecaoFicha(this.titulo, {super.key});
  final String titulo;

  @override
  Widget build(BuildContext context) => Text(
    titulo,
    style: Theme.of(context).textTheme.titleSmall?.copyWith(
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}

class CartaoInfo extends StatelessWidget {
  const CartaoInfo({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Column(
        children: [
          for (final (i, w) in children.indexed) ...[
            w,
            if (i < children.length - 1) const Divider(height: 1, indent: 48),
          ],
        ],
      ),
    );
  }
}

class LinhaInfo extends StatelessWidget {
  const LinhaInfo(this.icone, this.rotulo, this.valor, {super.key, this.onTap});
  final IconData icone;
  final String rotulo;
  final String valor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: Icon(icone, size: 20, color: cs.primary),
      title: Text(
        rotulo,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      subtitle: Text(valor, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

/// Cartão "vazio" para listas sem itens.
class CartaoVazio extends StatelessWidget {
  const CartaoVazio({super.key, required this.icone, required this.texto});
  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icone, size: 20, color: cs.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão de erro com "Tentar" para listas que falharam.
class CartaoErroLista extends StatelessWidget {
  const CartaoErroLista({
    super.key,
    required this.mensagem,
    required this.onTentar,
  });
  final String mensagem;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        dense: true,
        leading: Icon(Icons.cloud_off_rounded, color: cs.error, size: 20),
        title: Text(mensagem),
        trailing: TextButton(onPressed: onTentar, child: const Text('Tentar')),
      ),
    );
  }
}

/// Selo do nível de apoio (qualquer valor gravado, com rótulo legível).
class SeloApoio extends StatelessWidget {
  const SeloApoio({super.key, required this.nivel});
  final String nivel;

  @override
  Widget build(BuildContext context) {
    final cor = switch (tomDoNivelApoio(nivel)) {
      TomApoio.alto => Colors.green,
      TomApoio.medio => Colors.orange,
      TomApoio.baixo => Colors.deepOrange,
      TomApoio.oposicao => Colors.red,
      TomApoio.neutro => Colors.blueGrey,
    };
    return Chip(
      avatar: Icon(Icons.favorite_rounded, size: 16, color: cor.shade700),
      label: Text(rotuloNivelApoio(nivel)),
      backgroundColor: cor.withValues(alpha: 0.12),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: cor.withValues(alpha: 0.3)),
    );
  }
}
