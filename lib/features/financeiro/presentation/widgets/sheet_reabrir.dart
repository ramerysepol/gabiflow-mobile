import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/prestacao_models.dart';
import '../../domain/prestacao_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import 'fin_sheet.dart';

/// Reabrir prestacao com motivo obrigatorio. Devolve true quando reabriu.
Future<bool?> abrirReabrir(BuildContext context, Prestacao p) =>
    abrirSheetFin<bool>(context, (_) => _SheetReabrir(prestacao: p));

class _SheetReabrir extends ConsumerStatefulWidget {
  const _SheetReabrir({required this.prestacao});
  final Prestacao prestacao;

  @override
  ConsumerState<_SheetReabrir> createState() => _SheetReabrirState();
}

class _SheetReabrirState extends ConsumerState<_SheetReabrir> {
  final _motivo = TextEditingController();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    final invalido = validarMotivoReabertura(_motivo.text);
    if (invalido != null) {
      setState(() => _erro = invalido);
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(prestacoesDataSourceProvider)
          .reabrir(widget.prestacao.id, _motivo.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = mensagemErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.prestacao;
    return PopScope(
      canPop: !_enviando,
      child: FinSheetCorpo(
        titulo: 'Reabrir prestação',
        subtitulo: '${p.verbaNome} · ${rotuloCompetencia(p.competenciaMes)}',
        children: [
          const Text(
            'A reabertura fica registrada na linha do tempo e libera as alterações '
            'no mês. Depois de corrigir os lançamentos, feche o mês de novo para '
            'gerar uma nova prestação.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _motivo,
            enabled: !_enviando,
            minLines: 2,
            maxLines: 4,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: 'Motivo *',
              hintText: 'Ex.: nota fiscal chegou depois do fechamento',
              errorText: _erro,
            ),
          ),
          const SizedBox(height: 8),
          FinBotaoSheet(
            rotulo: 'Reabrir prestação',
            icone: Icons.lock_open_rounded,
            perigo: true,
            carregando: _enviando,
            onPressed: _confirmar,
          ),
          TextButton(
            onPressed: _enviando ? null : () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}
