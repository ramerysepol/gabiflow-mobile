import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_filtros.dart';
import '../providers/filtros_salvos_providers.dart';

/// Linha de chips com os filtros salvos: toque aplica, segurar remove.
class DemandaFiltrosSalvosBarra extends ConsumerWidget {
  const DemandaFiltrosSalvosBarra({
    super.key,
    required this.atual,
    required this.aoAplicar,
  });

  final DemandaFiltros atual;
  final ValueChanged<DemandaFiltros> aoAplicar;

  Future<void> _remover(
    BuildContext context,
    WidgetRef ref,
    FiltroSalvo f,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remover filtro salvo?'),
        content: Text('"${f.nome}" será removido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(filtrosSalvosProvider.notifier).remover(f.id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
      }
    }
  }

  /// Aplica o salvo preservando a busca digitada.
  DemandaFiltros _aplicado(FiltroSalvo f) =>
      f.filtros.copyWith(busca: atual.busca);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itens = ref.watch(filtrosSalvosProvider).itens;
    if (itens.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: itens.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = itens[i];
          return GestureDetector(
            onLongPress: () => _remover(context, ref, f),
            child: ActionChip(
              avatar: Icon(
                f.padrao ? Icons.star_rounded : Icons.bookmark_border_rounded,
                size: 16,
              ),
              label: Text(f.nome),
              tooltip: 'Toque para aplicar, segure para remover',
              onPressed: () => aoAplicar(_aplicado(f)),
            ),
          );
        },
      ),
    );
  }
}
