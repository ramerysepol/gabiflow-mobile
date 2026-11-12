import 'package:flutter/material.dart';

import '../../data/models/importacao_model.dart';
import 'campo_data.dart';

/// Uma tramitacao extraida pela IA, editavel (data, orgao, descricao) e removivel.
class TramitacaoImportadaTile extends StatefulWidget {
  const TramitacaoImportadaTile({
    super.key,
    required this.indice,
    required this.tramitacao,
    required this.onChanged,
    required this.onRemover,
  });

  final int indice;
  final TramitacaoImportada tramitacao;
  final ValueChanged<TramitacaoImportada> onChanged;
  final VoidCallback onRemover;

  @override
  State<TramitacaoImportadaTile> createState() =>
      _TramitacaoImportadaTileState();
}

class _TramitacaoImportadaTileState extends State<TramitacaoImportadaTile> {
  late final _orgao = TextEditingController(text: widget.tramitacao.orgao);
  late final _descricao = TextEditingController(
    text: widget.tramitacao.descricao,
  );

  @override
  void dispose() {
    _orgao.dispose();
    _descricao.dispose();
    super.dispose();
  }

  void _emitir({String? Function()? data}) => widget.onChanged(
    widget.tramitacao.copyWith(
      data: data,
      orgao: () => _orgao.text.trim().isEmpty ? null : _orgao.text.trim(),
      descricao: _descricao.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = widget.tramitacao;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  CampoData(
                    rotulo: 'Data da tramitação ${widget.indice + 1}',
                    valor: t.data,
                    destaque: t.data == null,
                    onChanged: (v) => _emitir(data: () => v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _orgao,
                    onChanged: (_) => _emitir(),
                    decoration: const InputDecoration(labelText: 'Órgão'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descricao,
                    minLines: 2,
                    maxLines: 5,
                    onChanged: (_) => _emitir(),
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remover tramitação ${widget.indice + 1}',
              onPressed: widget.onRemover,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
