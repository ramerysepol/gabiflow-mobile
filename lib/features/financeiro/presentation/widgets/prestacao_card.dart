import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/models/prestacao_models.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Acoes que o card dispara (a tela decide permissao e executa).
class AcoesPrestacao {
  const AcoesPrestacao({this.onFechar, this.onReabrir, this.onPdf, this.onCsv});
  final VoidCallback? onFechar;
  final VoidCallback? onReabrir;
  final VoidCallback? onPdf;
  final VoidCallback? onCsv;
}

/// Card de um mes: status, totais, pendencias, detalhe por rubrica e acoes.
class PrestacaoCard extends StatefulWidget {
  const PrestacaoCard({
    super.key,
    required this.mes,
    required this.verbaId,
    required this.prestacao,
    required this.futuro,
    required this.acoes,
    this.ocupado = false,
  });

  final String mes; // YYYY-MM
  final int verbaId;
  final Prestacao? prestacao;
  final bool futuro;
  final AcoesPrestacao acoes;
  final bool ocupado;

  @override
  State<PrestacaoCard> createState() => _PrestacaoCardState();
}

class _PrestacaoCardState extends State<PrestacaoCard> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = widget.prestacao;
    final fechada = p?.fechada ?? false;
    return Opacity(
      opacity: widget.futuro ? 0.6 : 1,
      child: FinCartao(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  fechada ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 18,
                  color: fechada ? corOk : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    rotuloCompetencia(widget.mes),
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                FinChip(
                  labelPrestacao[p?.status ?? 'aberta'] ?? 'Aberta',
                  fechada ? corOk : corNeutra,
                  ponto: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (p != null) _Totais(p) else _SemPrestacao(widget: widget),
            if (p?.fechadoEm != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Fechada em ${dataBr(p!.fechadoEm)}'
                  '${p.fechadoPorNome != null ? ' por ${p.fechadoPorNome}' : ''}',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 8),
            _Botoes(
              fechada: fechada,
              futuro: widget.futuro,
              temPrestacao: p != null,
              temPdf: p?.temPdf ?? false,
              acoes: widget.acoes,
              ocupado: widget.ocupado,
              aberto: _aberto,
              temRubricas: (p?.porRubrica.isNotEmpty ?? false),
              onAlternar: () => setState(() => _aberto = !_aberto),
            ),
            if (_aberto && p != null) _Rubricas(p),
          ],
        ),
      ),
    );
  }
}

class _Totais extends StatelessWidget {
  const _Totais(this.p);
  final Prestacao p;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget linha(String r, String v, {Color? cor, bool negrito = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  r,
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                ),
              ),
              Text(
                v,
                style: TextStyle(
                  fontSize: 13,
                  color: cor,
                  fontWeight: negrito ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );
    return Column(
      children: [
        linha('Despesas', formatarMoeda(p.despesas), negrito: true),
        linha('Receitas', formatarMoeda(p.receitas)),
        linha('Lançamentos', '${p.qtdLancamentos}'),
        linha(
          'Sem comprovante',
          '${p.qtdSemComprovante}',
          cor: p.qtdSemComprovante > 0 ? corAtencao : null,
          negrito: p.qtdSemComprovante > 0,
        ),
      ],
    );
  }
}

class _SemPrestacao extends StatelessWidget {
  const _SemPrestacao({required this.widget});
  final PrestacaoCard widget;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.futuro ? 'Mês futuro.' : 'Mês ainda não fechado.',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
          ),
        ),
        TextButton(
          onPressed: () => context.push(
            '/home/financeiro/lancamentos?competencia=${widget.mes}&verba=${widget.verbaId}',
          ),
          child: const Text('Ver lançamentos'),
        ),
      ],
    );
  }
}

class _Botoes extends StatelessWidget {
  const _Botoes({
    required this.fechada,
    required this.futuro,
    required this.temPrestacao,
    required this.temPdf,
    required this.acoes,
    required this.ocupado,
    required this.aberto,
    required this.temRubricas,
    required this.onAlternar,
  });

  final bool fechada;
  final bool futuro;
  final bool temPrestacao;
  final bool temPdf;
  final AcoesPrestacao acoes;
  final bool ocupado;
  final bool aberto;
  final bool temRubricas;
  final VoidCallback onAlternar;

  @override
  Widget build(BuildContext context) {
    final a = acoes;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        if (!fechada && !futuro && a.onFechar != null)
          FilledButton.tonalIcon(
            onPressed: ocupado ? null : a.onFechar,
            icon: const Icon(Icons.lock_outline_rounded, size: 18),
            label: const Text('Fechar mês'),
          ),
        if (temPrestacao && fechada) ...[
          if (temPdf && a.onPdf != null)
            OutlinedButton.icon(
              onPressed: ocupado ? null : a.onPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('PDF'),
            ),
          if (a.onCsv != null)
            OutlinedButton.icon(
              onPressed: ocupado ? null : a.onCsv,
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: const Text('CSV'),
            ),
          if (a.onReabrir != null)
            OutlinedButton.icon(
              onPressed: ocupado ? null : a.onReabrir,
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: const Text('Reabrir'),
            ),
        ],
        if (temRubricas)
          TextButton.icon(
            onPressed: onAlternar,
            icon: Icon(
              aberto ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            ),
            label: const Text('Rubricas'),
          ),
      ],
    );
  }
}

class _Rubricas extends StatelessWidget {
  const _Rubricas(this.p);
  final Prestacao p;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          for (final r in p.porRubrica)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      r.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    r.teto != null
                        ? '${formatarMoedaCompacta(r.valor)} / ${formatarMoedaCompacta(r.teto)}'
                        : formatarMoedaCompacta(r.valor),
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          if (p.observacoes != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  p.observacoes!,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
