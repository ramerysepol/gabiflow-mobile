import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/estorno_logica.dart';
import '../../domain/formatos.dart';
import '../providers/financeiro_providers.dart';
import 'campo_toque.dart';
import 'fin_sheet.dart';
import 'form_avisos.dart';

/// Estorna o lancamento (total ou parcial). Devolve o estorno criado.
Future<LancamentoDetalhe?> abrirSheetEstorno(
  BuildContext context,
  LancamentoDetalhe l,
) => abrirSheetFin<LancamentoDetalhe>(context, (_) => _SheetEstorno(l: l));

class _SheetEstorno extends ConsumerStatefulWidget {
  const _SheetEstorno({required this.l});
  final LancamentoDetalhe l;
  @override
  ConsumerState<_SheetEstorno> createState() => _SheetEstornoState();
}

class _SheetEstornoState extends ConsumerState<_SheetEstorno> {
  late final double _teto = tetoEstorno(
    valorTotal: widget.l.resumo.valor,
    valorRestante: widget.l.valorRestante,
  );
  late final _valor = TextEditingController(text: formatarMoeda(_teto));
  final _motivo = TextEditingController();
  bool _enviando = false;
  ErroFinanceiro? _erro;

  @override
  void dispose() {
    _valor.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    final v = valorDeTexto(_valor.text);
    if (_motivo.text.trim().isEmpty) {
      setState(
        () => _erro = const ErroFinanceiro('Informe o motivo do estorno.'),
      );
      return;
    }
    final erroValor = validarValorEstorno(v, _teto, formatarMoeda);
    if (erroValor != null) {
      setState(() => _erro = ErroFinanceiro(erroValor));
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final novo = await ref
          .read(lancamentosDataSourceProvider)
          .estornar(
            widget.l.id,
            valor: valorEnviadoEstorno(v!, _teto),
            motivo: _motivo.text,
          );
      if (!mounted) return;
      financeiroAtualizado(ref, lancamentoId: widget.l.id);
      Navigator.pop(context, novo);
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = ErroFinanceiro.de(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.l.resumo;
    return FinSheetCorpo(
      titulo: 'Estornar lançamento',
      subtitulo:
          '${r.descricao} · ${formatarMoeda(r.valor)}'
          '${(widget.l.valorEstornado ?? 0) > 0 ? ' · já estornado ${formatarMoeda(widget.l.valorEstornado!)}' : ''}',
      children: [
        TextField(
          controller: _valor,
          keyboardType: TextInputType.number,
          inputFormatters: [MascaraMoeda()],
          decoration: const InputDecoration(
            labelText: 'Valor estornado',
            helperText:
                'Valor total para estorno integral ou informe uma parte. Um novo '
                'lançamento "Estorno" abate o acumulado da rubrica.',
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _motivo,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Motivo *',
            hintText:
                'Ex.: devolução parcial pelo fornecedor, cobrança em duplicidade…',
          ),
        ),
        if (_erro != null) ...[
          const SizedBox(height: 12),
          ErroEnvioAviso(erro: _erro!),
        ],
        const SizedBox(height: 16),
        FinBotaoSheet(
          rotulo: 'Estornar',
          icone: Icons.undo_rounded,
          carregando: _enviando,
          onPressed: _confirmar,
        ),
      ],
    );
  }
}
