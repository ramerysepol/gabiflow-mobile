import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/cadastro_models.dart';
import '../../data/models/config_models.dart';
import '../../domain/config_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import 'fin_sheet.dart';

/// Cria ou edita uma rubrica da [verba]. Devolve true quando salvou.
Future<bool?> abrirFormRubrica(
  BuildContext context, {
  required VerbaCadastro verba,
  RubricaCadastro? rubrica,
  FinanceiroConfig? config,
}) => abrirSheetFin<bool>(
  context,
  (_) => _SheetRubrica(verba: verba, rubrica: rubrica, config: config),
);

class _SheetRubrica extends ConsumerStatefulWidget {
  const _SheetRubrica({required this.verba, this.rubrica, this.config});
  final VerbaCadastro verba;
  final RubricaCadastro? rubrica;
  final FinanceiroConfig? config;

  @override
  ConsumerState<_SheetRubrica> createState() => _SheetRubricaState();
}

class _SheetRubricaState extends ConsumerState<_SheetRubrica> {
  late RascunhoRubrica _r = widget.rubrica == null
      ? RascunhoRubrica.nova(widget.config)
      : RascunhoRubrica.de(widget.rubrica!);
  late final _nome = TextEditingController(text: _r.nome);
  late final _codigo = TextEditingController(text: _r.codigo);
  late final _teto = TextEditingController(text: _r.tetoValor);
  late final _pct = TextEditingController(text: _r.tetoPercentual);
  late final _ordem = TextEditingController(text: _r.ordem);
  bool _salvando = false;
  String? _erro;

  bool get _edicao => widget.rubrica != null;

  @override
  void dispose() {
    for (final c in [_nome, _codigo, _teto, _pct, _ordem]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final invalido = validarRubrica(_r);
    if (invalido != null) {
      setState(() => _erro = invalido);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final ds = ref.read(cadastrosDataSourceProvider);
      final payload = payloadRubrica(_r);
      if (_edicao) {
        await ds.atualizarRubrica(widget.verba.id, widget.rubrica!.id, payload);
      } else {
        await ds.criarRubrica(widget.verba.id, payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = mensagemErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final soNumeros = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    return FinSheetCorpo(
      titulo: _edicao ? 'Editar rubrica' : 'Nova rubrica',
      subtitulo: widget.verba.nome,
      children: [
        TextField(
          controller: _nome,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nome *',
            hintText: 'Ex.: Combustível',
          ),
          onChanged: (v) => _r = _r.copiar(nome: v),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _r.tipo,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: [
                  for (final e in tiposRubrica.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _r = _r.copiar(tipo: v)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _codigo,
                decoration: const InputDecoration(labelText: 'Código'),
                onChanged: (v) => _r = _r.copiar(codigo: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _teto,
                keyboardType: decimal,
                inputFormatters: soNumeros,
                decoration: const InputDecoration(
                  labelText: 'Teto em R\$',
                  hintText: 'sem teto',
                  prefixText: 'R\$ ',
                ),
                onChanged: (v) => _r = _r.copiar(tetoValor: v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _pct,
                keyboardType: decimal,
                inputFormatters: soNumeros,
                decoration: const InputDecoration(
                  labelText: 'Teto em %',
                  hintText: '% da verba',
                  suffixText: '%',
                ),
                onChanged: (v) => _r = _r.copiar(tetoPercentual: v),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Com os dois tetos, vale o menor. Em branco = sem teto.',
            style: TextStyle(fontSize: 12),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _ordem,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Ordem de exibição'),
          onChanged: (v) => _r = _r.copiar(ordem: v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Exige comprovante'),
          subtitle: const Text('Para marcar a despesa como paga'),
          value: _r.exigeComprovante,
          onChanged: (v) => setState(() => _r = _r.copiar(exigeComprovante: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Exige fornecedor'),
          subtitle: const Text('Obrigatório no lançamento'),
          value: _r.exigeFornecedor,
          onChanged: (v) => setState(() => _r = _r.copiar(exigeFornecedor: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rubrica ativa'),
          value: _r.ativo,
          onChanged: (v) => setState(() => _r = _r.copiar(ativo: v)),
        ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _erro!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 12),
        FinBotaoSheet(
          rotulo: _edicao ? 'Salvar' : 'Criar rubrica',
          icone: Icons.save_outlined,
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
