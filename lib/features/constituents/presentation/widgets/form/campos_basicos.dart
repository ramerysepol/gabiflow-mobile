import 'package:flutter/material.dart';

import '../../../../../core/formatacao/data_hora.dart';
import '../../../../../core/theme/design_tokens.dart';

/// Título de seção do formulário.
class TituloSecaoForm extends StatelessWidget {
  const TituloSecaoForm(this.titulo, {super.key});
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        titulo.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

/// Seletor de lista simples com opção "Selecione..." (vazio).
class SeletorForm extends StatelessWidget {
  const SeletorForm({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.opcoes,
    required this.onChanged,
  });

  final String rotulo;
  final String valor; // '' = sem seleção
  final List<({String valor, String rotulo})> opcoes;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final existe = opcoes.any((o) => o.valor == valor);
    return DropdownButtonFormField<String>(
      initialValue: existe ? valor : '',
      isExpanded: true,
      decoration: InputDecoration(labelText: rotulo),
      items: [
        const DropdownMenuItem(value: '', child: Text('Selecione...')),
        for (final o in opcoes)
          DropdownMenuItem(
            value: o.valor,
            child: Text(o.rotulo, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => onChanged(v ?? ''),
    );
  }
}

/// Campo de data (toque abre o seletor; "limpar" apaga).
class CampoDataForm extends StatelessWidget {
  const CampoDataForm({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.onChanged,
    this.primeira,
    this.ultima,
  });

  final String rotulo;
  final String valor; // YYYY-MM-DD ou ''
  final ValueChanged<String> onChanged;
  final DateTime? primeira;
  final DateTime? ultima;

  @override
  Widget build(BuildContext context) {
    final data = lerData(valor);
    final hoje = DateTime.now();
    return InkWell(
      onTap: () async {
        final escolhida = await showDatePicker(
          context: context,
          initialDate:
              data ?? DateTime(hoje.year - (primeira == null ? 30 : 0)),
          firstDate: primeira ?? DateTime(1900),
          lastDate: ultima ?? hoje,
          locale: const Locale('pt', 'BR'),
          helpText: rotulo,
        );
        if (escolhida != null) {
          onChanged(
            '${escolhida.year.toString().padLeft(4, '0')}-'
            '${escolhida.month.toString().padLeft(2, '0')}-'
            '${escolhida.day.toString().padLeft(2, '0')}',
          );
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: rotulo,
          suffixIcon: valor.isEmpty
              ? const Icon(Icons.calendar_today_outlined, size: 18)
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  tooltip: 'Limpar',
                  onPressed: () => onChanged(''),
                ),
        ),
        child: Text(
          data == null ? '—' : formatarData(data),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// Editor de lista de textos (etiquetas, interesses) com chips removíveis.
class EditorChipsForm extends StatefulWidget {
  const EditorChipsForm({
    super.key,
    required this.rotulo,
    required this.dica,
    required this.itens,
    required this.onChanged,
  });

  final String rotulo;
  final String dica;
  final List<String> itens;
  final ValueChanged<List<String>> onChanged;

  @override
  State<EditorChipsForm> createState() => _EditorChipsFormState();
}

class _EditorChipsFormState extends State<EditorChipsForm> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _adicionar(String bruto) {
    final t = bruto.trim();
    if (t.isEmpty || widget.itens.contains(t)) return;
    widget.onChanged([...widget.itens, t]);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.rotulo, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                decoration: InputDecoration(
                  hintText: widget.dica,
                  isDense: true,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: _adicionar,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Adicionar',
              onPressed: () => _adicionar(_ctrl.text),
            ),
          ],
        ),
        if (widget.itens.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final t in widget.itens)
                Chip(
                  label: Text(t),
                  onDeleted: () => widget.onChanged(
                    widget.itens.where((e) => e != t).toList(),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
