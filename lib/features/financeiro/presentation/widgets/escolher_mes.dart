import 'package:flutter/material.dart';

import '../../../../core/formatacao/competencia.dart';

/// Escolhe um mes ("YYYY-MM"): ano com setas e 12 meses. Cancelar devolve null.
Future<String?> escolherMes(BuildContext context, String? atual) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _EscolherMes(atual: atual ?? competenciaDe()),
  );
}

class _EscolherMes extends StatefulWidget {
  const _EscolherMes({required this.atual});
  final String atual;
  @override
  State<_EscolherMes> createState() => _EscolherMesState();
}

class _EscolherMesState extends State<_EscolherMes> {
  late int _ano =
      int.tryParse(widget.atual.substring(0, 4)) ?? DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => setState(() => _ano--),
              ),
              Text('$_ano', style: tt.titleMedium),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => setState(() => _ano++),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var m = 1; m <= 12; m++)
                ChoiceChip(
                  label: Text(
                    rotuloCompetencia(
                      '$_ano-${m.toString().padLeft(2, '0')}',
                    ).split('/').first,
                  ),
                  selected:
                      widget.atual == '$_ano-${m.toString().padLeft(2, '0')}',
                  onSelected: (_) => Navigator.pop(
                    context,
                    '$_ano-${m.toString().padLeft(2, '0')}',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
