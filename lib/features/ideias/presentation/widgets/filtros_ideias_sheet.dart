import 'package:flutter/material.dart';

import '../../domain/ideia_filtros.dart';
import '../../domain/ideia_vocabulario.dart';

/// Folha de filtros por status e esfera. [comEsfera] false na tela Ideias, onde
/// a web só filtra por status.
Future<FiltrosIdeia?> mostrarFiltrosIdeias(
  BuildContext context,
  FiltrosIdeia atual, {
  required bool comEsfera,
}) {
  return showModalBottomSheet<FiltrosIdeia>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Folha(atual, comEsfera),
  );
}

class _Folha extends StatefulWidget {
  const _Folha(this.inicial, this.comEsfera);
  final FiltrosIdeia inicial;
  final bool comEsfera;

  @override
  State<_Folha> createState() => _FolhaState();
}

class _FolhaState extends State<_Folha> {
  late FiltrosIdeia _f = widget.inicial;

  Widget _grupo(
    String titulo,
    List<OpcaoIdeia> opcoes,
    String atual,
    String todos,
    void Function(String) aoEscolher,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(todos),
              selected: atual == 'todos',
              onSelected: (_) => aoEscolher('todos'),
            ),
            for (final o in opcoes)
              ChoiceChip(
                label: Text(o.rotulo),
                selected: atual == o.valor,
                onSelected: (_) => aoEscolher(o.valor),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _grupo(
            'Status',
            statusIdeia,
            _f.status,
            'Todos os status',
            (v) => setState(() => _f = _f.copyWith(status: v)),
          ),
          if (widget.comEsfera) ...[
            const SizedBox(height: 16),
            _grupo(
              'Esfera',
              [
                for (final e in rotuloEsfera.entries)
                  OpcaoIdeia(e.key, e.value),
              ],
              _f.esfera,
              'Todas as esferas',
              (v) => setState(() => _f = _f.copyWith(esfera: v)),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  _f.copyWith(status: 'todos', esfera: 'todos'),
                ),
                child: const Text('Limpar'),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.pop(context, _f),
                child: const Text('Aplicar'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
