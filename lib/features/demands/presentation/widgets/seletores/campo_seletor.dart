import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';

/// Campo "somente toque" que abre um seletor; mostra o valor e um X para limpar.
class CampoSeletor extends StatelessWidget {
  const CampoSeletor({
    super.key,
    required this.rotulo,
    required this.placeholder,
    required this.aoTocar,
    this.valor,
    this.aoLimpar,
    this.aoEditar,
    this.icone = Icons.search,
    this.badge,
  });

  final String rotulo;
  final String placeholder;
  final String? valor;
  final VoidCallback aoTocar;
  final VoidCallback? aoLimpar;

  /// Lápis ao lado do valor (só para quem pode editar o cadastro).
  final VoidCallback? aoEditar;
  final IconData icone;

  /// Selo opcional ao lado do rótulo (ex.: IaBadge).
  final Widget? badge;

  Widget _sufixo(bool tem) {
    final limpar = tem && aoLimpar != null;
    final editar = tem && aoEditar != null;
    if (!limpar && !editar) return Icon(icone);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (editar)
          IconButton(
            tooltip: 'Editar "$valor"',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: aoEditar,
          ),
        if (limpar)
          IconButton(
            tooltip: 'Limpar',
            icon: const Icon(Icons.close_rounded),
            onPressed: aoLimpar,
          )
        else
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Icon(icone),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tem = valor != null && valor!.isNotEmpty;
    return Semantics(
      button: true,
      label: tem ? '$rotulo: $valor, alterar' : 'Escolher $rotulo',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: aoTocar,
        child: InputDecorator(
          decoration: InputDecoration(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Text(rotulo), if (badge != null) badge!],
            ),
            border: const OutlineInputBorder(),
            suffixIcon: _sufixo(tem),
          ),
          child: Text(
            tem ? valor! : placeholder,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: tem ? null : cs.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
