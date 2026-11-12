import 'package:flutter/material.dart';

import '../../domain/vocabulario.dart';

/// Lista suspensa da relacao da proposicao com o parlamentar.
class SeletorRelacao extends StatelessWidget {
  const SeletorRelacao({
    super.key,
    required this.valor,
    required this.onChanged,
  });
  final String valor;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: valor,
    decoration: const InputDecoration(labelText: 'Relação'),
    items: [
      for (final r in relacoes)
        DropdownMenuItem(value: r, child: Text(rotuloRelacao(r))),
    ],
    onChanged: (v) => onChanged(v ?? valor),
  );
}
