import 'package:flutter/material.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../data/models/cadastro_models.dart';
import '../../domain/form_lancamento.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'campo_toque.dart';
import 'escolher_opcao.dart';

/// "Mais detalhes": conta, metodo, no do documento, recorrencia e observacoes.
class FormCamposComplementares extends StatefulWidget {
  const FormCamposComplementares({
    super.key,
    required this.form,
    required this.alterar,
    required this.contas,
  });

  final FormLancamento form;
  final void Function(FormLancamento) alterar;
  final List<ContaFinanceira> contas;

  @override
  State<FormCamposComplementares> createState() => _ComplementaresState();
}

class _ComplementaresState extends State<FormCamposComplementares> {
  late final _doc = TextEditingController(text: widget.form.documentoFiscal);
  late final _obs = TextEditingController(text: widget.form.observacoes);

  @override
  void didUpdateWidget(covariant FormCamposComplementares old) {
    super.didUpdateWidget(old);
    if (widget.form.documentoFiscal != _doc.text) {
      _doc.text = widget.form.documentoFiscal;
    }
  }

  @override
  void dispose() {
    _doc.dispose();
    _obs.dispose();
    super.dispose();
  }

  FormLancamento get _f => widget.form;

  bool get _preenchido =>
      _f.contaId != null ||
      _f.metodo != null ||
      _f.documentoFiscal.isNotEmpty ||
      _f.observacoes.isNotEmpty ||
      _f.recorrencia != 'nenhuma';

  String? _nomeConta() {
    for (final c in widget.contas) {
      if (c.id == _f.contaId) return c.nome;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      initiallyExpanded: _preenchido,
      tilePadding: EdgeInsets.zero,
      title: const Text('Mais detalhes'),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        CampoToque(
          rotulo: 'Conta',
          valor: _nomeConta(),
          vazio: '—',
          onTap: () async {
            final r = await escolherOpcao<int>(
              context,
              titulo: 'Conta',
              rotuloNenhum: 'Sem conta',
              selecionado: _f.contaId,
              opcoes: [for (final c in widget.contas) OpcaoFin(c.id, c.nome)],
            );
            if (r != null) widget.alterar(_f.copiar(contaId: r.valor));
          },
        ),
        const SizedBox(height: 12),
        CampoToque(
          rotulo: 'Método',
          valor: _f.metodo == null ? null : labelMetodo[_f.metodo],
          vazio: '—',
          onTap: () async {
            final r = await escolherOpcao<String>(
              context,
              titulo: 'Método',
              rotuloNenhum: 'Sem método',
              selecionado: _f.metodo,
              opcoes: [
                for (final e in labelMetodo.entries) OpcaoFin(e.key, e.value),
              ],
            );
            if (r != null) widget.alterar(_f.copiar(metodo: r.valor));
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _doc,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Nº do documento (NF/recibo)',
            hintText: 'Ex.: NF-e 000.123',
            counterText: '',
          ),
          onChanged: (v) => widget.alterar(_f.copiar(documentoFiscal: v)),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _f.recorrencia,
          decoration: const InputDecoration(labelText: 'Repetir'),
          items: [
            for (final e in labelRecorrencia.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) widget.alterar(_f.copiar(recorrencia: v));
          },
        ),
        if (_f.recorrencia != 'nenhuma') ...[
          const SizedBox(height: 12),
          CampoToque(
            rotulo: 'Até',
            valor: _f.recorrenciaFim == null ? null : dataBr(_f.recorrenciaFim),
            vazio: 'Sem data final',
            icone: Icons.event_outlined,
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: lerDia(_f.recorrenciaFim) ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (d != null)
                widget.alterar(_f.copiar(recorrenciaFim: dataIso(d)));
            },
            onLimpar: () => widget.alterar(_f.copiar(recorrenciaFim: null)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Os próximos meses são criados como "Previsto" automaticamente, '
              'no início de cada mês (a partir de ${rotuloCompetencia(_f.competencia)}).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Observações'),
          onChanged: (v) => widget.alterar(_f.copiar(observacoes: v)),
        ),
      ],
    );
  }
}
