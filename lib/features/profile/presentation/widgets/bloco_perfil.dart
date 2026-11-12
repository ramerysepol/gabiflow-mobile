import 'package:flutter/material.dart';

/// Seção com título em caixa alta e cartão arredondado — mesmo visual do hub.
class SecaoPerfil extends StatelessWidget {
  const SecaoPerfil({super.key, required this.titulo, required this.children});

  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            titulo,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// Linha de navegação/ação do hub.
class AcaoPerfil extends StatelessWidget {
  const AcaoPerfil({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.descricao,
    required this.onTap,
    this.destrutiva = false,
  });

  final IconData icone;
  final String rotulo;
  final String descricao;
  final VoidCallback onTap;
  final bool destrutiva;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icone, color: destrutiva ? cs.error : cs.primary),
      title: Text(
        rotulo,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: destrutiva ? cs.error : cs.onSurface,
        ),
      ),
      subtitle: Text(descricao, style: const TextStyle(fontSize: 12)),
      trailing: Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
      onTap: onTap,
    );
  }
}

/// Linha só de leitura (rótulo + valor).
class LinhaPerfil extends StatelessWidget {
  const LinhaPerfil({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.valor,
  });

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icone, color: cs.primary),
      title: Text(
        rotulo,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      ),
      subtitle: Text(
        valor,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: cs.onSurface,
        ),
      ),
      dense: true,
    );
  }
}
