import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/widgets/app_empty_state.dart';
import '../../../domain/lista_vazia_municipes.dart';
import '../../providers/constituent_provider.dart';

/// Lista vazia coerente com o que está ativo (aniversário, filtros, busca ou
/// base realmente vazia). Só convida a cadastrar quando a base está vazia.
class ListaVaziaMunicipesWidget extends ConsumerWidget {
  const ListaVaziaMunicipesWidget({
    super.key,
    required this.estado,
    required this.onLimpar,
    required this.onEscolherData,
    required this.onAjustar,
    required this.onCadastrar,
  });

  final ConstituentListState estado;
  final VoidCallback onLimpar;
  final VoidCallback onEscolherData;
  final VoidCallback onAjustar;
  final VoidCallback onCadastrar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeCriar = ref.watch(
      temPermissaoProvider(Permissoes.eleitoresCriar),
    );
    final v = montarListaVazia(
      filtros: estado.filters,
      busca: estado.searchQuery,
      podeCriar: podeCriar,
    );
    return AppEmptyState(
      title: v.titulo,
      subtitle: v.subtitulo,
      actionLabel: v.mostrarCadastrar
          ? 'Cadastrar munícipe'
          : v.mostrarEscolherData
          ? 'Escolher outra data'
          : null,
      onAction: v.mostrarCadastrar ? onCadastrar : onEscolherData,
      acoesSecundarias: [
        if (v.mostrarAjustar)
          TextButton(
            onPressed: onAjustar,
            child: const Text('Ajustar filtros'),
          ),
        if (v.rotuloLimpar != null)
          TextButton(onPressed: onLimpar, child: Text(v.rotuloLimpar!)),
      ],
    );
  }
}
