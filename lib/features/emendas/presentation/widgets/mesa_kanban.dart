import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'cartao_destinacao.dart';

/// Kanban por status. Mover (arrastar com toque longo ou pelo botão do
/// cartão) abre a mudança de status.
class MesaKanban extends StatelessWidget {
  const MesaKanban({
    super.key,
    required this.itens,
    required this.contadores,
    required this.aoMover,
    this.totaisColuna = const {},
    this.colunasCarregando = const {},
    this.aoCarregarMais,
  });

  final List<DestinacaoResumo> itens;
  final ContadoresDestinacoes contadores;

  /// Total de cada coluna no servidor (para saber se há mais a carregar).
  final Map<String, int> totaisColuna;
  final Set<String> colunasCarregando;
  final void Function(String status)? aoCarregarMais;

  /// Nulo quando o usuário não pode editar.
  final void Function(DestinacaoResumo d, String? destino)? aoMover;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenH,
        vertical: 8,
      ),
      itemCount: statusKanban.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final s = statusKanban[i];
        final doStatus = itens.where((d) => d.status == s).toList();
        return _Coluna(
          status: s,
          itens: doStatus,
          total: contadores.porStatus[s] ?? doStatus.length,
          valor:
              contadores.valorPorStatus[s] ??
              doStatus.fold<double>(0, (a, d) => a + d.valor),
          aoMover: aoMover,
          restantes: (totaisColuna[s] ?? doStatus.length) - doStatus.length,
          carregandoMais: colunasCarregando.contains(s),
          aoCarregarMais: aoCarregarMais == null
              ? null
              : () => aoCarregarMais!(s),
        );
      },
    );
  }
}

class _Coluna extends StatelessWidget {
  const _Coluna({
    required this.status,
    required this.itens,
    required this.total,
    required this.valor,
    required this.aoMover,
    required this.restantes,
    required this.carregandoMais,
    required this.aoCarregarMais,
  });

  final int restantes;
  final bool carregandoMais;
  final VoidCallback? aoCarregarMais;
  final String status;
  final List<DestinacaoResumo> itens;
  final int total;
  final double valor;
  final void Function(DestinacaoResumo d, String? destino)? aoMover;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cor = Color(corDoStatus(status));
    return DragTarget<DestinacaoResumo>(
      onWillAcceptWithDetails: (det) =>
          aoMover != null && det.data.status != status,
      onAcceptWithDetails: (det) => aoMover?.call(det.data, status),
      builder: (_, candidatos, __) => Container(
        width: 292,
        decoration: BoxDecoration(
          color: candidatos.isNotEmpty
              ? cor.withValues(alpha: 0.10)
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border(top: BorderSide(color: cor, width: 3)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rotulo(rotuloStatusDestinacao, status),
                      style: tt.titleSmall,
                    ),
                  ),
                  Text(
                    '$total · ${formatarMoedaCompacta(valor)}',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Expanded(
              child: itens.isEmpty
                  ? Center(
                      child: Text(
                        'Vazio',
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                      itemCount: itens.length + (restantes > 0 ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        if (i == itens.length) {
                          return _CarregarMais(
                            restantes: restantes,
                            carregando: carregandoMais,
                            aoTocar: aoCarregarMais,
                          );
                        }
                        return _ItemArrastavel(
                          d: itens[i],
                          aoMover: aoMover,
                          largura: 276,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemArrastavel extends StatelessWidget {
  const _ItemArrastavel({
    required this.d,
    required this.aoMover,
    required this.largura,
  });

  final DestinacaoResumo d;
  final void Function(DestinacaoResumo d, String? destino)? aoMover;
  final double largura;

  @override
  Widget build(BuildContext context) {
    final cartao = CartaoDestinacao(
      d: d,
      mostrarStatus: false,
      aoTocar: () => context.push('/home/emendas/destinacoes/${d.id}'),
      aoMover: aoMover == null ? null : () => aoMover!(d, null),
    );
    if (aoMover == null) return cartao;
    return LongPressDraggable<DestinacaoResumo>(
      data: d,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: largura,
          child: Opacity(
            opacity: 0.92,
            child: CartaoDestinacao(d: d, mostrarStatus: false, aoTocar: () {}),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cartao),
      child: cartao,
    );
  }
}

class _CarregarMais extends StatelessWidget {
  const _CarregarMais({
    required this.restantes,
    required this.carregando,
    required this.aoTocar,
  });

  final int restantes;
  final bool carregando;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    if (carregando) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return TextButton(
      onPressed: aoTocar,
      child: Text('Carregar mais ($restantes)'),
    );
  }
}
