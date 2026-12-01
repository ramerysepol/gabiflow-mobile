import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/modulos.dart';
import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/demanda_model.dart';
import '../../../domain/detalhe_logica.dart';
import 'detalhe_acoes.dart';
import 'detalhe_cabecalho.dart';
import 'detalhe_pedido.dart';
import 'detalhe_secoes.dart';

/// Conteúdo do detalhe: cabeçalho, PEDIDO, ações e seções recolhíveis.
class DetalheCorpo extends ConsumerWidget {
  const DetalheCorpo({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agendaAtiva = ref.watch(moduloHabilitadoProvider(Modulos.eventos));
    final permissoes = PermissoesDetalhe(
      status: ref.watch(temPermissaoProvider(Permissoes.demandasStatus)),
      editar: ref.watch(temPermissaoProvider(Permissoes.demandasEditar)),
      documento:
          ref.watch(temPermissaoProvider(Permissoes.documentosGerar)) &&
          ref.watch(temPermissaoProvider(Permissoes.documentosCriar)),
      agendar:
          agendaAtiva &&
          ref.watch(temPermissaoProvider(Permissoes.agendaCriar)),
    );
    const gap = SizedBox(height: 14);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      children: [
        DetalheCabecalho(demanda: demanda),
        gap,
        DetalhePedido(demanda: demanda),
        gap,
        DetalheAcoes(demanda: demanda, permissoes: permissoes),
        gap,
        DetalheSecoes(demanda: demanda),
      ],
    );
  }
}
