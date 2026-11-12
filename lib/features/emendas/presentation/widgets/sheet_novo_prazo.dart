import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../domain/emendas_vocabulario.dart';
import '../providers/emendas_providers.dart';

/// Cria um prazo ligado à destinação. Devolve true se criou.
Future<bool> mostrarSheetNovoPrazo(
  BuildContext context, {
  required int emendaId,
  int? destinacaoId,
}) async {
  final r = await abrirSheetDemanda<bool>(
    context,
    (_) => _SheetPrazo(emendaId: emendaId, destinacaoId: destinacaoId),
  );
  return r ?? false;
}

class _SheetPrazo extends ConsumerStatefulWidget {
  const _SheetPrazo({required this.emendaId, required this.destinacaoId});
  final int emendaId;
  final int? destinacaoId;

  @override
  ConsumerState<_SheetPrazo> createState() => _State();
}

class _State extends ConsumerState<_SheetPrazo> {
  String _tipo = 'indicacao';
  DateTime _data = DateTime.now();
  final _descricao = TextEditingController();
  final _alertar = TextEditingController(text: '7');
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _descricao.dispose();
    _alertar.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _salvar() async {
    if (_descricao.text.trim().isEmpty) {
      setState(() => _erro = 'Descreva o prazo.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref.read(emendasDataSourceProvider).criarPrazo(widget.emendaId, {
        'tipo': _tipo,
        'descricao': _descricao.text.trim(),
        'data': _iso(_data),
        'alertarDias': (int.tryParse(_alertar.text) ?? 7).clamp(0, 365),
        if (widget.destinacaoId != null) 'destinacaoId': widget.destinacaoId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DemandaSheetCorpo(
      titulo: 'Novo prazo',
      children: [
        DropdownButtonFormField<String>(
          initialValue: _tipo,
          decoration: const InputDecoration(
            labelText: 'Tipo',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final t in rotuloTipoPrazo.entries)
              DropdownMenuItem(value: t.key, child: Text(t.value)),
          ],
          onChanged: (v) => setState(() => _tipo = v ?? _tipo),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _data,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (d != null && mounted) setState(() => _data = d);
          },
          icon: const Icon(Icons.event_outlined),
          label: Text('Data: ${formatarData(_data)}'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descricao,
          maxLength: 255,
          decoration: const InputDecoration(
            labelText: 'Descrição',
            hintText: 'Ex.: Enviar plano de trabalho ao Transferegov',
            border: OutlineInputBorder(),
          ),
        ),
        TextField(
          controller: _alertar,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Alertar quantos dias antes',
            border: OutlineInputBorder(),
          ),
        ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _erro!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 14),
        DemandaBotaoSheet(
          rotulo: 'Salvar prazo',
          carregando: _enviando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
