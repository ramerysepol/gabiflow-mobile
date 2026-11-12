import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Cabecalho e dados do lancamento: chips, valor, datas, vinculos.
class DetalheDados extends StatelessWidget {
  const DetalheDados({super.key, required this.d});
  final LancamentoDetalhe d;

  @override
  Widget build(BuildContext context) {
    final l = d.resumo;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sinal = l.tipo == 'receita'
        ? '+'
        : l.tipo == 'estorno'
        ? '−'
        : '';
    final corValor = l.tipo == 'receita'
        ? corOk
        : l.tipo == 'estorno'
        ? corEstorno
        : null;
    final recorrencia = d.recorrencia != null
        ? '${labelRecorrencia[tipoDeRrule(d.recorrencia)]}'
              '${d.recorrenciaFim != null ? ' até ${dataBr(d.recorrenciaFim)}' : ''}'
        : (d.recorrenciaPaiId != null
              ? 'Gerado por recorrência (#${d.recorrenciaPaiId})'
              : null);
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ChipTipo(l.tipo),
              ChipStatus(l.status),
              ChipOrigem(l.origem),
              if (l.tipo == 'despesa')
                ChipComprovante(
                  tem: l.temComprovante,
                  exige: l.rubricaExigeComprovante,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$sinal${formatarMoeda(l.valor)}',
            style: tt.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: corValor,
            ),
          ),
          const SizedBox(height: 4),
          Text(l.descricao, style: tt.titleMedium),
          const SizedBox(height: 2),
          Text(
            '#${l.id} · ${l.rubricaNome} · ${l.verbaNome} · competência ${rotuloCompetencia(l.competenciaMes)}',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const Divider(height: 24),
          _Linha(
            'Vencimento',
            l.vencimento != null ? dataBr(l.vencimento) : null,
          ),
          _Linha(
            l.tipo == 'receita' ? 'Recebimento' : 'Pagamento',
            l.pagamento != null ? dataBr(l.pagamento) : null,
          ),
          _Linha(
            'Método',
            l.metodo != null ? labelMetodo[l.metodo] ?? l.metodo : null,
          ),
          _Linha('Conta', l.contaNome),
          _Linha(
            'Fornecedor',
            l.fornecedorNome == null
                ? null
                : '${l.fornecedorNome}${l.fornecedorDocumento != null ? '\n${formatarDocumento(l.fornecedorDocumento)}' : ''}',
          ),
          _Linha('Nº do documento', l.documentoFiscal),
          _Linha('Recorrência', recorrencia),
          _Linha('CEAP (cód. documento)', d.ceapCodDocumento),
          _Linha(
            'Criado',
            d.criadoEm == null
                ? null
                : '${dataBr(d.criadoEm)}${d.criadoPor != null ? ' · ${d.criadoPor}' : ''}',
          ),
          if (d.estornadoId != null)
            _LinhaToque(
              'Estorna o lançamento',
              '#${d.estornadoId}',
              () =>
                  context.push('/home/financeiro/lancamentos/${d.estornadoId}'),
            ),
          if (d.recorrenciaPaiId != null && d.recorrencia == null)
            _LinhaToque(
              'Lançamento de origem',
              '#${d.recorrenciaPaiId}',
              () => context.push(
                '/home/financeiro/lancamentos/${d.recorrenciaPaiId}',
              ),
            ),
          if (d.observacoes != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(d.observacoes!, style: tt.bodyMedium),
            ),
          ],
          if (l.emendaId != null || l.demandaId != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (l.emendaId != null)
                  ActionChip(
                    avatar: const Icon(Icons.link_rounded, size: 16),
                    label: Text(
                      'Emenda: ${l.emendaObjeto ?? '#${l.emendaId}'}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () =>
                        context.push('/home/emendas/destinacoes/${l.emendaId}'),
                  ),
                if (l.demandaId != null)
                  ActionChip(
                    avatar: const Icon(Icons.link_rounded, size: 16),
                    label: Text(
                      'Demanda ${l.demandaProtocolo ?? '#${l.demandaId}'}',
                    ),
                    onPressed: () =>
                        context.push('/home/demands/${l.demandaId}'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);
  final String rotulo;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    if (valor == null || valor!.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              rotulo,
              style: tt.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(valor!, style: tt.bodyMedium)),
        ],
      ),
    );
  }
}

class _LinhaToque extends StatelessWidget {
  const _LinhaToque(this.rotulo, this.valor, this.onTap);
  final String rotulo;
  final String valor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              rotulo,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              decoration: TextDecoration.underline,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    ),
  );
}
