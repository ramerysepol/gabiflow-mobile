import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/exportacao_opcoes.dart';

/// Formulário das opções de exportação (colunas, tratamentos, PDF).
class OpcoesExportacaoForm extends StatelessWidget {
  const OpcoesExportacaoForm({
    super.key,
    required this.opcoes,
    required this.nomeController,
    required this.tituloController,
    required this.onChanged,
  });

  final OpcoesExportacao opcoes;
  final TextEditingController nomeController;
  final TextEditingController tituloController;
  final ValueChanged<OpcoesExportacao> onChanged;

  @override
  Widget build(BuildContext context) {
    final o = opcoes;
    final ehPdf = o.formato == FormatoExportacao.pdf;
    final usaFonte = o.formato != FormatoExportacao.csv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<FormatoExportacao>(
          showSelectedIcon: false,
          segments: [
            for (final f in FormatoExportacao.values)
              ButtonSegment(value: f, label: Text(f.rotulo)),
          ],
          selected: {o.formato},
          onSelectionChanged: (s) => onChanged(o.copyWith(formato: s.first)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: AppSpacing.md),
          child: Text(
            o.formato.descricao,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        TextField(
          controller: nomeController,
          decoration: const InputDecoration(
            labelText: 'Nome do arquivo (opcional)',
            isDense: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Text(
              'Colunas (${o.colunas.length})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            TextButton(
              onPressed: () => onChanged(
                o.copyWith(colunas: [for (final c in colunasExportacao) c.id]),
              ),
              child: const Text('Todas'),
            ),
            TextButton(
              onPressed: () =>
                  onChanged(o.copyWith(colunas: colunasExportacaoPadrao)),
              child: const Text('Padrão'),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 0,
          children: [
            for (final c in colunasExportacao)
              FilterChip(
                label: Text(c.rotulo, style: const TextStyle(fontSize: 12)),
                selected: o.colunas.contains(c.id),
                visualDensity: VisualDensity.compact,
                onSelected: (sel) {
                  // Mantém a ordem do painel, não a ordem dos toques.
                  final marcadas = {...o.colunas};
                  sel ? marcadas.add(c.id) : marcadas.remove(c.id);
                  onChanged(
                    o.copyWith(
                      colunas: [
                        for (final x in colunasExportacao)
                          if (marcadas.contains(x.id)) x.id,
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Remover telefones duplicados'),
          subtitle: const Text('Mantém um registro por número'),
          value: o.removerTelefonesDuplicados,
          onChanged: (v) =>
              onChanged(o.copyWith(removerTelefonesDuplicados: v)),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Primeira letra maiúscula'),
          subtitle: const Text('"ADEMIR DE JESUS" vira "Ademir de Jesus"'),
          value: o.primeiraLetraMaiuscula,
          onChanged: (v) => onChanged(o.copyWith(primeiraLetraMaiuscula: v)),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Incluir cabeçalho'),
          value: o.incluirCabecalho,
          onChanged: (v) => onChanged(o.copyWith(incluirCabecalho: v)),
        ),
        if (usaFonte) ...[
          const Divider(),
          if (ehPdf)
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Retrato')),
                ButtonSegment(value: true, label: Text('Paisagem')),
              ],
              selected: {o.paisagem},
              onSelectionChanged: (s) =>
                  onChanged(o.copyWith(paisagem: s.first)),
            ),
          if (ehPdf) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: tituloController,
              decoration: const InputDecoration(
                labelText: 'Título do documento (opcional)',
                isDense: true,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  initialValue: o.fonte,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Fonte',
                    isDense: true,
                  ),
                  items: [
                    for (final f in fontesPdf)
                      DropdownMenuItem(value: f.valor, child: Text(f.rotulo)),
                  ],
                  onChanged: (v) => onChanged(o.copyWith(fonte: v)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: o.tamanhoFonte,
                  decoration: const InputDecoration(
                    labelText: 'Tamanho',
                    isDense: true,
                  ),
                  items: [
                    for (final t in tamanhosFontePdf)
                      DropdownMenuItem(value: t, child: Text('$t pt')),
                  ],
                  onChanged: (v) => onChanged(o.copyWith(tamanhoFonte: v)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
