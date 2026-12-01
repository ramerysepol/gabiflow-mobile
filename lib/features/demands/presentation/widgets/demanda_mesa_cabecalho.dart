import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/demanda_filtros.dart';

/// Faixa de ações da Mesa, com rótulo: Quadro, Painel e Ordenar (este abre o
/// menu de ordenação e "Salvar filtro atual"). O título "Demandas" já está no
/// cabeçalho do aplicativo, então não se repete aqui.
class DemandaMesaCabecalho extends StatelessWidget {
  const DemandaMesaCabecalho({
    super.key,
    required this.ordem,
    required this.aoOrdenar,
    required this.aoSalvar,
  });

  final String ordem;
  final ValueChanged<String> aoOrdenar;
  final VoidCallback aoSalvar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: _Botao(
              icone: Icons.view_kanban_outlined,
              rotulo: 'Quadro',
              aoTocar: () => context.push('/home/demands/kanban'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Botao(
              icone: Icons.insights_outlined,
              rotulo: 'Painel',
              aoTocar: () => context.push('/home/demands/painel'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PopupMenuButton<String>(
              tooltip: 'Ordenar e salvar filtro',
              onSelected: (v) => v == '__salvar' ? aoSalvar() : aoOrdenar(v),
              itemBuilder: (_) => [
                for (final e in DemandaFiltros.ordens.entries)
                  CheckedPopupMenuItem(
                    value: e.key,
                    checked: ordem == e.key,
                    child: Text(e.value),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: '__salvar',
                  child: Text('Salvar filtro atual…'),
                ),
              ],
              child: const _Botao(icone: Icons.sort_rounded, rotulo: 'Ordenar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao({required this.icone, required this.rotulo, this.aoTocar});
  final IconData icone;
  final String rotulo;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final conteudo = Container(
      constraints: const BoxConstraints(minHeight: 44),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 18, color: cs.primary),
          const SizedBox(width: 6),
          Text(
            rotulo,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    if (aoTocar == null) return conteudo;
    return Semantics(
      button: true,
      label: rotulo,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: aoTocar,
        child: conteudo,
      ),
    );
  }
}
