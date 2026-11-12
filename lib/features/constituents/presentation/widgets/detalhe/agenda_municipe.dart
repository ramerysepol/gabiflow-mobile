import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/auth/modulos.dart';
import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../../agenda/domain/parametros_novo_evento.dart';
import '../../../../agenda/presentation/providers/eventos_vinculados_providers.dart';
import '../../../../agenda/presentation/widgets/eventos_vinculados_lista.dart';
import 'info_widgets.dart';

/// "Agenda" na ficha: compromissos ligados ao munícipe (próximos primeiro,
/// depois os passados recentes). Some sem permissão de ver agenda ou com o
/// módulo de eventos desligado.
class AgendaDoMunicipe extends ConsumerWidget {
  const AgendaDoMunicipe({super.key, required this.municipeId, this.nome});

  final String municipeId;
  final String? nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(municipeId);
    final habilitado = ref.watch(moduloHabilitadoProvider(Modulos.eventos));
    final podeVer = ref.watch(temPermissaoProvider(Permissoes.agendaVer));
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.agendaCriar));
    if (id == null || !habilitado || !podeVer) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const TituloSecaoFicha('Agenda'),
            if (podeCriar)
              TextButton.icon(
                onPressed: () => context.push(
                  rotaNovoEvento(eleitorId: id, eleitorNome: nome),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Novo', style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
        EventosVinculadosLista(
          eventos: ref.watch(eventosDoMunicipeProvider(id)),
          aoTentarDeNovo: () => ref.invalidate(eventosDoMunicipeProvider(id)),
        ),
      ],
    );
  }
}
