import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';

/// Escolhe a linha do sorteio. Devolve o número da linha (1..total), 0 para
/// remover o sorteio ativo, ou nulo se cancelou.
Future<int?> abrirSorteio(
  BuildContext context, {
  required int total,
  required int? linhaAtual,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SorteioSheet(total: total, linhaAtual: linhaAtual),
  );
}

class _SorteioSheet extends StatefulWidget {
  const _SorteioSheet({required this.total, required this.linhaAtual});
  final int total;
  final int? linhaAtual;

  @override
  State<_SorteioSheet> createState() => _SorteioSheetState();
}

class _SorteioSheetState extends State<_SorteioSheet> {
  late final _linha = TextEditingController(
    text: widget.linhaAtual?.toString() ?? '',
  );
  String? _erro;

  @override
  void dispose() {
    _linha.dispose();
    super.dispose();
  }

  void _manual() {
    final n = int.tryParse(_linha.text.trim());
    if (n == null || n < 1 || n > widget.total) {
      setState(() => _erro = 'Informe uma linha de 1 a ${widget.total}.');
      return;
    }
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sorteio', style: Theme.of(context).textTheme.titleMedium),
          Text(
            'Sorteia um munícipe dentro do resultado filtrado (${widget.total} registros).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: widget.total < 1
                ? null
                : () => Navigator.pop(
                    context,
                    Random.secure().nextInt(widget.total) + 1,
                  ),
            icon: const Icon(Icons.casino_rounded),
            label: const Text('Sortear agora'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _linha,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Ou escolha a linha',
              hintText: 'Ex.: 59',
              errorText: _erro,
              suffixIcon: IconButton(
                icon: const Icon(Icons.check_rounded),
                onPressed: _manual,
              ),
            ),
            onSubmitted: (_) => _manual(),
          ),
          if (widget.linhaAtual != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 0),
              child: const Text('Remover sorteio'),
            ),
        ],
      ),
    );
  }
}
