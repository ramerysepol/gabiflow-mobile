import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/command_center_providers.dart';
import 'ia_candidato_picker.dart';

/// Barra com o candidato em análise (mesmo contexto do Command Center) e o
/// botão para escolher/trocar — equivale ao SeletorCandidato das páginas web.
class CandidatoContextoBarra extends ConsumerWidget {
  const CandidatoContextoBarra({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(iaContextoProvider);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: OutlinedButton.icon(
        onPressed: () => showIaCandidatoPicker(context),
        icon: const Icon(Icons.person_search_rounded, size: 18),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            ctx == null
                ? 'Selecione um candidato'
                : '${ctx.nomeCandidato} · ${ctx.siglaPartido}',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: cs.onSurface),
          ),
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }
}
