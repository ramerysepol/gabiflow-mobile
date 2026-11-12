import 'package:flutter/material.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/models/saldo_models.dart';
import '../../domain/form_lancamento.dart';
import '../../domain/formatos.dart';
import '../../domain/status_logica.dart';
import '../../domain/vocabulario.dart';
import 'campo_toque.dart';
import 'escolher_mes.dart';
import 'escolher_opcao.dart';
import 'fin_cores.dart';

/// Campos principais: tipo, rubrica, descricao, valor, competencia, datas e status.
class FormCamposPrincipais extends StatefulWidget {
  const FormCamposPrincipais({
    super.key,
    required this.form,
    required this.alterar,
    required this.verbas,
    required this.editando,
    this.rubricaNomeFallback,
  });

  final FormLancamento form;
  final void Function(FormLancamento) alterar;
  final List<SaldoVerba> verbas;
  final bool editando;
  final String? rubricaNomeFallback;

  @override
  State<FormCamposPrincipais> createState() => _PrincipaisState();
}

class _PrincipaisState extends State<FormCamposPrincipais> {
  late final _descricao = TextEditingController(text: widget.form.descricao);
  late final _valor = TextEditingController(
    text: widget.form.valor == null ? '' : formatarMoeda(widget.form.valor),
  );

  @override
  void didUpdateWidget(covariant FormCamposPrincipais old) {
    super.didUpdateWidget(old);
    // Mudancas vindas de fora (ex.: "Preencher com a nota") atualizam os campos.
    if (widget.form.descricao != _descricao.text) {
      _descricao.text = widget.form.descricao;
    }
    final v = widget.form.valor;
    if (valorDeTexto(_valor.text) != v) {
      _valor.text = v == null ? '' : formatarMoeda(v);
    }
  }

  @override
  void dispose() {
    _descricao.dispose();
    _valor.dispose();
    super.dispose();
  }

  FormLancamento get _f => widget.form;

  SaldoRubrica? _saldoDa(int? id) {
    for (final v in widget.verbas) {
      for (final r in v.rubricas) {
        if (r.rubrica.id == id) return r;
      }
    }
    return null;
  }

  String _textoSaldo(SaldoRubrica s) {
    if (_f.tipo == 'receita') return '';
    if (s.teto == null || s.saldo == null) {
      return 'gasto ${formatarMoedaCompacta(s.gasto + s.previsto)}';
    }
    return 'saldo ${formatarMoedaCompacta(s.saldo)}';
  }

  Future<void> _escolherRubrica() async {
    final opcoes = <OpcaoFin<int>>[
      for (final v in widget.verbas)
        for (final r in v.rubricas)
          if (r.rubrica.tipo == _f.tipo)
            OpcaoFin(
              r.rubrica.id,
              r.rubrica.nome,
              subtitulo: _textoSaldo(r).isEmpty ? null : _textoSaldo(r),
              grupo: v.nome,
            ),
    ];
    final r = await escolherOpcao<int>(
      context,
      titulo: 'Rubrica',
      opcoes: opcoes,
      selecionado: _f.rubricaId,
      comBusca: true,
    );
    if (r?.valor != null) widget.alterar(_f.copiar(rubricaId: r!.valor));
  }

  Future<void> _escolherData({required bool vencimento}) async {
    final atual = lerDia(vencimento ? _f.vencimento : _f.pagamento);
    final d = await showDatePicker(
      context: context,
      initialDate: atual ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    final iso = dataIso(d);
    if (vencimento) {
      widget.alterar(_f.copiar(vencimento: iso));
    } else {
      widget.alterar(
        _f.copiar(
          pagamento: iso,
          status: widget.editando ? _f.status : statusRealizado(_f.tipo),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final realizado = statusRealizado(_f.tipo);
    final saldo = _saldoDa(_f.rubricaId);
    final nomeRubrica = saldo?.rubrica.nome ?? widget.rubricaNomeFallback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'despesa',
              label: Text('Despesa'),
              icon: Icon(Icons.arrow_downward_rounded),
            ),
            ButtonSegment(
              value: 'receita',
              label: Text('Receita'),
              icon: Icon(Icons.arrow_upward_rounded),
            ),
          ],
          selected: {_f.tipo},
          onSelectionChanged: widget.editando
              ? null
              : (s) => widget.alterar(
                  _f.copiar(
                    tipo: s.first,
                    rubricaId: null,
                    status: 'previsto',
                    pagamento: null,
                  ),
                ),
        ),
        if (widget.editando)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Tipo e status mudam pelas ações do detalhe',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 14),
        CampoToque(
          rotulo: 'Rubrica *',
          valor: nomeRubrica == null
              ? null
              : (saldo == null || _f.tipo == 'receita'
                    ? nomeRubrica
                    : '$nomeRubrica · ${_textoSaldo(saldo)}'),
          vazio: 'Escolha a rubrica…',
          onTap: _escolherRubrica,
        ),
        if (saldo != null && _f.tipo == 'despesa')
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              saldo.teto != null
                  ? 'Teto ${formatarMoedaCompacta(saldo.teto)} · ${saldo.percentual.round()}% usado'
                  : 'Sem teto',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: corAlerta(saldo.alerta)),
            ),
          ),
        const SizedBox(height: 14),
        TextField(
          controller: _descricao,
          maxLength: 255,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Descrição *',
            hintText: _f.tipo == 'despesa'
                ? 'Ex.: Combustível do veículo do gabinete — NF 1234'
                : 'Ex.: Reembolso de despesa',
            counterText: '',
          ),
          onChanged: (v) => widget.alterar(_f.copiar(descricao: v)),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _valor,
                keyboardType: TextInputType.number,
                inputFormatters: [MascaraMoeda()],
                decoration: const InputDecoration(
                  labelText: 'Valor *',
                  hintText: 'R\$ 0,00',
                ),
                onChanged: (v) =>
                    widget.alterar(_f.copiar(valor: valorDeTexto(v))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CampoToque(
                rotulo: 'Competência *',
                valor: rotuloCompetencia(_f.competencia),
                icone: Icons.calendar_month_outlined,
                onTap: () async {
                  final m = await escolherMes(context, _f.competencia);
                  if (m != null) widget.alterar(_f.copiar(competencia: m));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: CampoToque(
                rotulo: 'Vencimento',
                valor: _f.vencimento == null ? null : dataBr(_f.vencimento),
                vazio: '—',
                icone: Icons.event_outlined,
                onTap: () => _escolherData(vencimento: true),
                onLimpar: () => widget.alterar(_f.copiar(vencimento: null)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CampoToque(
                rotulo: _f.tipo == 'receita' ? 'Recebimento' : 'Pagamento',
                valor: _f.pagamento == null ? null : dataBr(_f.pagamento),
                vazio: '—',
                icone: Icons.event_available_outlined,
                onTap: () => _escolherData(vencimento: false),
                onLimpar: () => widget.alterar(_f.copiar(pagamento: null)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (!widget.editando)
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'previsto',
                label: Text(labelStatus['previsto']!),
              ),
              ButtonSegment(
                value: realizado,
                label: Text(labelStatus[realizado]!),
              ),
            ],
            selected: {_f.status},
            onSelectionChanged: (s) =>
                widget.alterar(_f.copiar(status: s.first)),
          ),
      ],
    );
  }
}
