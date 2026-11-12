import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../../demands/data/models/demanda_model.dart';
import '../../../demands/domain/pedido_emenda_logica.dart'
    show formatarReais, valorDeTexto;
import '../../../demands/presentation/widgets/municipe_picker.dart';
import '../../../demands/presentation/widgets/seletores/seletor_responsavel.dart';
import '../../../demands/presentation/widgets/valor_moeda_formatter.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/nova_destinacao_logica.dart';
import '../../../demands/presentation/widgets/seletores/campo_seletor.dart';

/// Passo 3: área, objeto, valor, origem, responsável, solicitante e datas.
class NovaPassoPedido extends StatefulWidget {
  const NovaPassoPedido({
    super.key,
    required this.f,
    required this.opcoes,
    required this.erros,
    required this.saldo,
    required this.aoMudar,
  });

  final NovaDestinacaoForm f;
  final OpcoesEmendas opcoes;
  final Map<String, String> erros;
  final double? saldo;
  final VoidCallback aoMudar;

  @override
  State<NovaPassoPedido> createState() => _State();
}

class _State extends State<NovaPassoPedido> {
  late final _objeto = TextEditingController(text: widget.f.objeto);
  late final _valor = TextEditingController(
    text: widget.f.valor == null ? '' : formatarReais(widget.f.valor!),
  );
  late final _benef = TextEditingController(
    text: widget.f.beneficiariosEstimados?.toString() ?? '',
  );
  late final _obs = TextEditingController(text: widget.f.observacoes);

  NovaDestinacaoForm get _f => widget.f;

  @override
  void dispose() {
    for (final c in [_objeto, _valor, _benef, _obs]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherMunicipe() async {
    final m = await escolherMunicipe(context);
    if (m == null) return;
    _f
      ..eleitorId = int.tryParse(m.id)
      ..municipeNome = m.nome;
    widget.aoMudar();
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _f.dataSolicitacao,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      _f.dataSolicitacao = d;
      widget.aoMudar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    const gap = SizedBox(height: 12);
    final excede = excedeSaldo(_f.valor, widget.saldo);
    final resp = widget.opcoes.responsaveis
        .where((r) => r.id == _f.responsavelUserId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('O que será feito e quanto custa?', style: tt.titleSmall),
        Text(
          'Descreva o objeto como vai constar no ofício de indicação.',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        gap,
        DropdownButtonFormField<String>(
          initialValue: _f.area,
          decoration: const InputDecoration(
            labelText: 'Área *',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final a in rotuloArea.entries)
              DropdownMenuItem(value: a.key, child: Text(a.value)),
          ],
          onChanged: (v) {
            _f.area = v ?? _f.area;
            widget.aoMudar();
          },
        ),
        gap,
        TextField(
          controller: _valor,
          keyboardType: TextInputType.number,
          inputFormatters: [ValorMoedaFormatter()],
          onChanged: (v) {
            _f.valor = valorDeTexto(v);
            widget.aoMudar();
          },
          decoration: InputDecoration(
            labelText: 'Valor *',
            errorText: widget.erros['valor'],
            helperText: excede
                ? 'Excede o saldo da emenda; será pedida confirmação ao salvar.'
                : null,
            helperStyle: const TextStyle(color: Color(0xFFB45309)),
            border: const OutlineInputBorder(),
          ),
        ),
        gap,
        TextField(
          controller: _objeto,
          minLines: 3,
          maxLines: 6,
          onChanged: (v) => _f.objeto = v,
          decoration: InputDecoration(
            labelText: 'Objeto *',
            hintText:
                'Ex.: Aquisição de ambulância tipo A para a UBS do Centro',
            errorText: widget.erros['objeto'],
            border: const OutlineInputBorder(),
          ),
        ),
        gap,
        DropdownButtonFormField<String>(
          initialValue: _f.origem,
          decoration: const InputDecoration(
            labelText: 'Origem do pedido',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final o in rotuloOrigem.entries)
              DropdownMenuItem(value: o.key, child: Text(o.value)),
          ],
          onChanged: (v) {
            _f.origem = v ?? _f.origem;
            widget.aoMudar();
          },
        ),
        gap,
        SeletorResponsavel(
          responsaveis: [
            for (final r in widget.opcoes.responsaveis)
              DemandaPessoa(id: r.id, nome: r.nome),
          ],
          selecionado: resp == null
              ? null
              : DemandaPessoa(id: resp.id, nome: resp.nome),
          rotulo: 'Responsável no gabinete',
          rotuloNenhum: 'Ninguém ainda',
          aoAlterar: (p) {
            _f.responsavelUserId = p?.id;
            widget.aoMudar();
          },
        ),
        if (_f.demandaId != null) ...[
          gap,
          ListTile(
            tileColor: cs.surfaceContainerHighest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            leading: const Icon(Icons.assignment_outlined),
            title: Text(_f.demandaRotulo ?? 'Demanda #${_f.demandaId}'),
            trailing: IconButton(
              tooltip: 'Desvincular',
              icon: const Icon(Icons.link_off),
              onPressed: () {
                _f
                  ..demandaId = null
                  ..demandaRotulo = null;
                if (_f.origem == 'demanda') _f.origem = 'gabinete';
                widget.aoMudar();
              },
            ),
          ),
        ],
        gap,
        CampoSeletor(
          rotulo: 'Quem pediu (munícipe)',
          placeholder: 'Toque para buscar o munícipe',
          valor: _f.eleitorId == null
              ? null
              : (_f.municipeNome ?? 'Munícipe #${_f.eleitorId}'),
          icone: Icons.person_search_outlined,
          aoTocar: _escolherMunicipe,
          aoLimpar: () {
            _f
              ..eleitorId = null
              ..municipeNome = null;
            widget.aoMudar();
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: Text(
            'Recebe aviso pelo WhatsApp quando o status mudar (se tiver telefone).',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        gap,
        OutlinedButton.icon(
          onPressed: _escolherData,
          icon: const Icon(Icons.event_outlined),
          label: Text(
            'Data da solicitação: ${formatarData(_f.dataSolicitacao)}',
          ),
        ),
        gap,
        TextField(
          controller: _benef,
          keyboardType: TextInputType.number,
          onChanged: (v) => _f.beneficiariosEstimados = int.tryParse(v.trim()),
          decoration: const InputDecoration(
            labelText: 'Beneficiários estimados',
            border: OutlineInputBorder(),
          ),
        ),
        gap,
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 4,
          onChanged: (v) => _f.observacoes = v,
          decoration: const InputDecoration(
            labelText: 'Observações internas',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}
