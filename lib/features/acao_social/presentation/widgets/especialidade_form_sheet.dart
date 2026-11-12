import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/gestao_models.dart';
import '../../domain/categoria_especialidade.dart';

class DadosEspecialidade {
  const DadosEspecialidade(this.nome, this.categoria, this.ordem, this.ativo);
  final String nome;
  final String categoria; // token
  final int ordem;
  final bool ativo;
}

/// Formulario de especialidade do catalogo (criar/editar). Devolve os dados
/// ou nulo se cancelado. O slug nao e' editavel (chave usada por eventos).
class EspecialidadeFormSheet extends StatefulWidget {
  const EspecialidadeFormSheet({
    super.key,
    this.existente,
    required this.ordemPadrao,
  });

  final EspecialidadeCatalogo? existente;
  final int ordemPadrao;

  static Future<DadosEspecialidade?> mostrar(
    BuildContext context, {
    EspecialidadeCatalogo? existente,
    required int ordemPadrao,
  }) {
    return showModalBottomSheet<DadosEspecialidade>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => EspecialidadeFormSheet(
        existente: existente,
        ordemPadrao: ordemPadrao,
      ),
    );
  }

  @override
  State<EspecialidadeFormSheet> createState() => _EspecialidadeFormSheetState();
}

class _EspecialidadeFormSheetState extends State<EspecialidadeFormSheet> {
  late final _nome = TextEditingController(text: widget.existente?.nome ?? '');
  late final _categoria = TextEditingController(
    text: rotuloCategoria(widget.existente?.categoria ?? 'saude'),
  );
  late final _ordem = TextEditingController(
    text: '${widget.existente?.ordem ?? widget.ordemPadrao}',
  );
  late bool _ativo = widget.existente?.ativo ?? true;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _categoria.dispose();
    _ordem.dispose();
    super.dispose();
  }

  void _salvar() {
    if (_nome.text.trim().isEmpty) {
      setState(() => _erro = 'Informe o nome da especialidade.');
      return;
    }
    Navigator.of(context).pop(
      DadosEspecialidade(
        _nome.text.trim(),
        tokenCategoria(_categoria.text),
        int.tryParse(_ordem.text.trim()) ?? 0,
        _ativo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.existente != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editando ? 'Editar especialidade' : 'Nova especialidade',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nome *',
                errorText: _erro,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _categoria,
              decoration: InputDecoration(
                labelText: 'Categoria *',
                helperText: 'Escolha uma sugestão ou digite outra.',
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down_rounded),
                  tooltip: 'Sugestões',
                  onSelected: (v) => setState(() => _categoria.text = v),
                  itemBuilder: (_) => [
                    for (final s in sugestoesCategoria)
                      PopupMenuItem(value: s.$2, child: Text(s.$2)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _ordem,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ordem de exibição (opcional)',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ativa'),
              subtitle: const Text(
                'Desativada some da escolha em novos eventos.',
              ),
              value: _ativo,
              onChanged: (v) => setState(() => _ativo = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(onPressed: _salvar, child: const Text('Salvar')),
          ],
        ),
      ),
    );
  }
}
