import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../domain/filtros_lancamentos.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/prestacao_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';
import 'fin_sheet.dart';

/// Confirmacao de "Fechar mes": totais, pendencias (despesas sem comprovante)
/// e observacoes. Devolve [ResultadoFechamento.fechado] quando o mes foi
/// fechado e [ResultadoFechamento.emAndamento] quando o proxy desistiu (502/
/// 504/524) mas o servidor segue gerando o PDF.
Future<ResultadoFechamento?> abrirFecharMes(
  BuildContext context, {
  required int verbaId,
  required String verbaNome,
  required String mes,
}) => abrirSheetFin<ResultadoFechamento>(
  context,
  (_) => _SheetFecharMes(verbaId: verbaId, verbaNome: verbaNome, mes: mes),
);

enum ResultadoFechamento { fechado, emAndamento }

class _SheetFecharMes extends ConsumerStatefulWidget {
  const _SheetFecharMes({
    required this.verbaId,
    required this.verbaNome,
    required this.mes,
  });
  final int verbaId;
  final String verbaNome;
  final String mes;

  @override
  ConsumerState<_SheetFecharMes> createState() => _SheetFecharMesState();
}

class _SheetFecharMesState extends ConsumerState<_SheetFecharMes> {
  final _obs = TextEditingController();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(prestacoesDataSourceProvider)
          .fechar(
            verbaId: widget.verbaId,
            competencia: widget.mes,
            observacoes: _obs.text,
          );
      if (mounted) Navigator.pop(context, ResultadoFechamento.fechado);
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        if (mounted) Navigator.pop(context, ResultadoFechamento.emAndamento);
        return;
      }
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
    final filtros = FiltrosLancamentos(
      competencia: widget.mes,
      verba: widget.verbaId,
      limit: 200,
    );
    final lista = ref.watch(lancamentosListaProvider(filtros));
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_enviando,
      child: FinSheetCorpo(
        titulo: 'Fechar ${rotuloCompetencia(widget.mes)}',
        subtitulo:
            '${widget.verbaNome} · gera a prestação em PDF/CSV e bloqueia alterações no mês',
        children: [
          lista.when(
            loading: () => const FinCarregando(blocos: 1, altura: 90),
            error: (e, _) => FinErro(
              erro: e,
              onTentar: () => ref.invalidate(lancamentosListaProvider(filtros)),
            ),
            data: (r) {
              final pend = pendenciasDoFechamento(r.items);
              final previstos = qtdPrevistos(r.items);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Resumo(
                    linhas: [
                      (
                        'Lançamentos',
                        '${r.total}${previstos > 0 ? ' ($previstos previsto${previstos > 1 ? 's' : ''})' : ''}',
                      ),
                      ('Despesas', formatarMoeda(r.totais.despesas)),
                      ('Receitas', formatarMoeda(r.totais.receitas)),
                      ('Pago', formatarMoeda(r.totais.pago)),
                    ],
                  ),
                  if (pend.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: corAtencao.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pend.length} lançamento${pend.length > 1 ? 's' : ''} sem comprovante',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          for (final l in pend.take(8))
                            InkWell(
                              onTap: () => context.push(
                                '/home/financeiro/lancamentos/${l.id}',
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l.descricao,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                    Text(formatarMoeda(l.valor)),
                                  ],
                                ),
                              ),
                            ),
                          if (pend.length > 8)
                            Text('e mais ${pend.length - 8}…'),
                          const SizedBox(height: 6),
                          const Text(
                            'Eles entram na prestação marcados como pendentes. '
                            'Anexe os comprovantes antes, se possível.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextField(
                    controller: _obs,
                    enabled: !_enviando,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      labelText: 'Observações (vão para a prestação)',
                      hintText: 'Ex.: comprovantes da NF 123 em trânsito',
                    ),
                  ),
                  if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_erro!, style: TextStyle(color: cs.error)),
                    ),
                  if (_enviando)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Gerando a prestação… isso pode levar até 2 minutos. Não feche o aplicativo.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  FinBotaoSheet(
                    rotulo: pend.isNotEmpty
                        ? 'Fechar mesmo com pendências'
                        : 'Fechar mês',
                    icone: Icons.lock_outline_rounded,
                    carregando: _enviando,
                    onPressed: _confirmar,
                  ),
                  TextButton(
                    onPressed: _enviando
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.linhas});
  final List<(String, String)> linhas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (final (r, v) in linhas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      r,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
