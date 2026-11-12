import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/permissoes_municipes.dart';
import '../avancados/construtor_filtros_sheet.dart';
import '../etiquetas/etiquetas_sheet.dart';
import '../exportar/exportar_sheet.dart';
import '../sorteio/sorteio_sheet.dart';
import '../../providers/constituent_provider.dart';
import 'filtros_bar.dart';

/// Segunda faixa de atalhos da lista: filtros avançados, sorteio, mapa,
/// estatísticas, exportar e etiquetas.
class FerramentasBar extends ConsumerWidget {
  const FerramentasBar({super.key});

  Future<void> _avancados(BuildContext context, WidgetRef ref) async {
    final estado = ref.read(constituentListProvider);
    final novas = await abrirConstrutorFiltros(
      context,
      estado.filters.avancados,
    );
    if (novas == null) return;
    await ref
        .read(constituentListProvider.notifier)
        .aplicarFiltros(estado.filters.copyWith(avancados: novas));
  }

  Future<void> _sorteio(BuildContext context, WidgetRef ref) async {
    final estado = ref.read(constituentListProvider);
    final total = estado.sorteio?.total ?? estado.total;
    final linha = await abrirSorteio(
      context,
      total: total,
      linhaAtual: estado.filters.linhaSorteio,
    );
    if (linha == null) return;
    await ref
        .read(constituentListProvider.notifier)
        .aplicarFiltros(
          estado.filters.copyWith(linhaSorteio: linha == 0 ? null : linha),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(constituentListProvider);
    final f = estado.filters;
    final busca = estado.searchQuery.isEmpty ? null : estado.searchQuery;
    final qtdAvancados = f.avancados.where((x) => x.valido).length;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: [
          ChipFiltro(
            icon: Icons.filter_alt_rounded,
            label: qtdAvancados > 0 ? 'Avançados ($qtdAvancados)' : 'Avançados',
            ativo: qtdAvancados > 0,
            onTap: () => _avancados(context, ref),
          ),
          const SizedBox(width: AppSpacing.sm),
          ChipFiltro(
            icon: Icons.casino_rounded,
            label: f.linhaSorteio != null
                ? 'Sorteio (${f.linhaSorteio})'
                : 'Sorteio',
            ativo: f.linhaSorteio != null,
            onTap: () => _sorteio(context, ref),
          ),
          const SizedBox(width: AppSpacing.sm),
          ChipFiltro(
            icon: Icons.map_rounded,
            label: 'Mapa',
            ativo: false,
            onTap: () => context.push('/home/constituents/mapa'),
          ),
          const SizedBox(width: AppSpacing.sm),
          ChipFiltro(
            icon: Icons.bar_chart_rounded,
            label: 'Estatísticas',
            ativo: false,
            onTap: () => context.push('/home/constituents/estatisticas'),
          ),
          SePodeVer(
            permissao: permissaoExportarMunicipes,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: AppSpacing.sm),
                ChipFiltro(
                  icon: Icons.download_rounded,
                  label: 'Exportar',
                  ativo: false,
                  onTap: () => abrirExportacao(
                    context,
                    filtros: f,
                    busca: busca,
                    total: estado.total,
                  ),
                ),
              ],
            ),
          ),
          SePodeVer(
            permissao: Permissoes.eleitoresListar,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: AppSpacing.sm),
                ChipFiltro(
                  icon: Icons.local_post_office_rounded,
                  label: 'Etiquetas',
                  ativo: false,
                  onTap: () =>
                      abrirEtiquetas(context, filtros: f, busca: busca),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
