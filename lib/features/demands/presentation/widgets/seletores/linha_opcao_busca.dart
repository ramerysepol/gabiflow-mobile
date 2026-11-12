import 'package:flutter/material.dart';

import '../../../domain/busca_opcoes.dart';
import 'texto_realcado.dart';

/// Uma linha do seletor: título/secundário com realce, selo "nova", marca de
/// selecionado e (para quem pode editar) o lápis discreto.
class LinhaOpcaoBusca extends StatelessWidget {
  const LinhaOpcaoBusca({
    super.key,
    required this.titulo,
    this.secundario,
    this.trechosTitulo = const [],
    this.trechosSecundario = const [],
    this.icone,
    this.selecionada = false,
    this.nova = false,
    required this.aoTocar,
    this.aoEditar,
  });

  final String titulo;
  final String? secundario;
  final List<Trecho> trechosTitulo;
  final List<Trecho> trechosSecundario;
  final IconData? icone;
  final bool selecionada;
  final bool nova;
  final VoidCallback aoTocar;
  final VoidCallback? aoEditar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fim = <Widget>[
      if (nova)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            'nova',
            style: tt.labelSmall?.copyWith(color: cs.onPrimaryContainer),
          ),
        ),
      if (selecionada) Icon(Icons.check_rounded, color: cs.primary),
      if (aoEditar != null)
        IconButton(
          tooltip: 'Editar "$titulo"',
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          color: cs.onSurfaceVariant,
          onPressed: aoEditar,
        ),
    ];
    return ListTile(
      dense: true,
      leading: icone != null ? Icon(icone) : null,
      title: TextoRealcado(titulo, trechosTitulo, estilo: tt.bodyMedium),
      subtitle: secundario == null
          ? null
          : TextoRealcado(
              secundario!,
              trechosSecundario,
              estilo: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
      trailing: fim.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < fim.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  fim[i],
                ],
              ],
            ),
      onTap: aoTocar,
    );
  }
}
