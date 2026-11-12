import 'package:flutter/material.dart';

/// Resultado do diálogo "Salvar filtro atual".
typedef NovoFiltroSalvo = ({String nome, bool padrao});

Future<NovoFiltroSalvo?> pedirNomeFiltro(BuildContext context) {
  return showDialog<NovoFiltroSalvo>(
    context: context,
    builder: (_) => const _SalvarFiltroDialog(),
  );
}

class _SalvarFiltroDialog extends StatefulWidget {
  const _SalvarFiltroDialog();

  @override
  State<_SalvarFiltroDialog> createState() => _SalvarFiltroDialogState();
}

class _SalvarFiltroDialogState extends State<_SalvarFiltroDialog> {
  final _nome = TextEditingController();
  bool _padrao = false;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _ok() {
    final n = _nome.text.trim();
    if (n.isEmpty) return;
    Navigator.pop(context, (nome: n, padrao: _padrao));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Salvar filtro atual'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nome,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome do filtro',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _ok(),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Usar como padrão ao abrir a Mesa'),
            value: _padrao,
            onChanged: (v) => setState(() => _padrao = v ?? false),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _ok, child: const Text('Salvar')),
      ],
    );
  }
}
