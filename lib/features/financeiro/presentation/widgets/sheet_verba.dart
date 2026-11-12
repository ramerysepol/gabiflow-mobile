import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/cadastro_models.dart';
import '../../domain/config_logica.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_gestao_providers.dart';
import 'campo_toque.dart';
import 'fin_sheet.dart';

/// Cria (verba nula) ou edita uma verba. Devolve true quando salvou.
Future<bool?> abrirFormVerba(BuildContext context, {VerbaCadastro? verba}) =>
    abrirSheetFin<bool>(context, (_) => _SheetVerba(verba: verba));

class _SheetVerba extends ConsumerStatefulWidget {
  const _SheetVerba({this.verba});
  final VerbaCadastro? verba;

  @override
  ConsumerState<_SheetVerba> createState() => _SheetVerbaState();
}

class _SheetVerbaState extends ConsumerState<_SheetVerba> {
  late final _nome = TextEditingController(text: widget.verba?.nome ?? '');
  late final _valor = TextEditingController(
    text: (widget.verba?.valor ?? 0) > 0
        ? formatarMoeda(widget.verba!.valor)
        : '',
  );
  late String _tipo = widget.verba?.tipo ?? 'outra';
  late String _periodo = widget.verba?.periodicidade ?? 'mensal';
  late bool _ativa = widget.verba?.ativo ?? true;
  bool _salvando = false;
  String? _erro;

  bool get _edicao => widget.verba != null;

  @override
  void dispose() {
    _nome.dispose();
    _valor.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_nome.text.trim().length < 2) {
      setState(() => _erro = 'Informe o nome da verba (mínimo 2 letras).');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final payload = {
      'nome': _nome.text.trim(),
      'tipo': _tipo,
      'periodicidade': _periodo,
      'valor': valorDeTexto(_valor.text) ?? 0,
      if (_edicao) 'ativo': _ativa,
    };
    try {
      final ds = ref.read(cadastrosDataSourceProvider);
      if (_edicao) {
        await ds.atualizarVerba(widget.verba!.id, payload);
      } else {
        await ds.criarVerba(payload);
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
    return FinSheetCorpo(
      titulo: _edicao ? 'Editar verba' : 'Nova verba',
      subtitulo: 'A verba é o envelope; as rubricas dividem o valor em tetos.',
      children: [
        TextField(
          controller: _nome,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nome da verba *'),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _tipo,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: [
            for (final e in labelTipoVerba.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _tipo = v ?? _tipo),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _periodo,
          decoration: const InputDecoration(labelText: 'Período'),
          items: [
            for (final e in periodicidades.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _periodo = v ?? _periodo),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _valor,
          keyboardType: TextInputType.number,
          inputFormatters: [MascaraMoeda()],
          decoration: InputDecoration(
            labelText: 'Valor ${_periodo == 'anual' ? 'anual' : 'mensal'}',
            helperText: _periodo == 'anual'
                ? 'Para os tetos, vale 1/12 do valor anual por mês.'
                : null,
          ),
        ),
        if (_edicao)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Verba ativa'),
            value: _ativa,
            onChanged: (v) => setState(() => _ativa = v),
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
          rotulo: _edicao ? 'Salvar' : 'Criar verba',
          icone: Icons.save_outlined,
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
