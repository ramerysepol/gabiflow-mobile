import 'package:flutter/material.dart';

import '../../domain/atalhos_modulos.dart';
import '../../domain/cores_atalhos.dart';
import 'icones_atalhos.dart';

/// Item arrastado vai para o Overlay, fora de qualquer Material: o decorador
/// garante um Material (necessario ao ListTile/Ink) e uma sombra.
Widget decoradorProxyComMaterial(
  Widget child,
  int index,
  Animation<double> animation,
) => AnimatedBuilder(
  animation: animation,
  builder: (context, filho) => Material(
    elevation: 6 * Curves.easeOut.transform(animation.value),
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: filho,
  ),
  child: child,
);

class TituloSecaoPersonalizar extends StatelessWidget {
  const TituloSecaoPersonalizar(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    ),
  );
}

/// Atalho ja escolhido: "–" remove na hora; alca reordena.
class ItemEscolhido extends StatelessWidget {
  const ItemEscolhido({
    super.key,
    required this.atalho,
    required this.indice,
    required this.aoRemover,
  });
  final AtalhoModulo atalho;
  final int indice;
  final VoidCallback aoRemover;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(
      iconesAtalhos[atalho.id] ?? Icons.apps_rounded,
      color: corDoAtalho(atalho.id),
    ),
    title: Text(atalho.titulo),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Remover ${atalho.titulo}',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: aoRemover,
        ),
        ReorderableDragStartListener(
          index: indice,
          child: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Icons.drag_handle_rounded),
          ),
        ),
      ],
    ),
  );
}

/// Atalho do catalogo: "+" acrescenta na hora (se houver vaga).
class ItemDisponivel extends StatelessWidget {
  const ItemDisponivel({
    super.key,
    required this.atalho,
    required this.jaEscolhido,
    required this.bloqueado,
    required this.aoAdicionar,
  });
  final AtalhoModulo atalho;
  final bool jaEscolhido;
  final bool bloqueado;
  final VoidCallback aoAdicionar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      enabled: !bloqueado,
      leading: Icon(
        iconesAtalhos[atalho.id] ?? Icons.apps_rounded,
        color: bloqueado ? null : corDoAtalho(atalho.id),
      ),
      title: Text(atalho.titulo),
      subtitle: bloqueado ? const Text('Limite de 6 atalhos') : null,
      trailing: jaEscolhido
          ? Icon(Icons.check_circle, color: cs.primary)
          : IconButton(
              tooltip: 'Adicionar ${atalho.titulo}',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: bloqueado ? null : aoAdicionar,
            ),
      onTap: jaEscolhido || bloqueado ? null : aoAdicionar,
    );
  }
}
