import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/models/demanda_model.dart';
import '../providers/selecao_demandas_provider.dart';
import 'demanda_card.dart';

/// Card da Mesa ligado ao modo de seleção (long press entra, toque alterna).
class DemandaMesaItem extends ConsumerWidget {
  const DemandaMesaItem({super.key, required this.demanda});
  final DemandaResumo demanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.read(selecaoDemandasProvider.notifier);
    final emSelecao = ref.watch(selecaoDemandasProvider.select((s) => s.ativo));
    final marcada = ref.watch(
      selecaoDemandasProvider.select((s) => s.contem(demanda.id)),
    );
    final pode = ref.watch(temPermissaoProvider(Permissoes.demandasStatus));
    return DemandaCard(
      demanda: demanda,
      modoSelecao: emSelecao,
      selecionada: marcada,
      onTap: () => emSelecao
          ? sel.alternar(demanda.id)
          : context.push('/home/demands/${demanda.id}'),
      onLongPress: !pode
          ? null
          : () {
              HapticFeedback.mediumImpact();
              emSelecao ? sel.alternar(demanda.id) : sel.iniciar(demanda.id);
            },
    );
  }
}
