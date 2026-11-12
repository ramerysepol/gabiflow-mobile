import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/presentation/widgets/municipe_picker.dart';
import '../../../demands/presentation/widgets/seletores/campo_seletor.dart';
import '../../domain/vinculos_evento.dart';
import 'seletor_demanda.dart';

/// Campos opcionais "Munícipe" e "Demanda" do formulário do evento.
/// Um campo sem permissão de busca só aparece se já houver vínculo (para
/// poder remover).
class CamposVinculoEvento extends ConsumerWidget {
  const CamposVinculoEvento({
    super.key,
    required this.municipe,
    required this.demanda,
    required this.aoMudarMunicipe,
    required this.aoMudarDemanda,
  });

  final VinculoEvento? municipe;
  final VinculoEvento? demanda;
  final ValueChanged<VinculoEvento?> aoMudarMunicipe;
  final ValueChanged<VinculoEvento?> aoMudarDemanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verMunicipes =
        ref.watch(temPermissaoProvider(Permissoes.eleitoresListar)) ||
        municipe != null;
    final verDemandas =
        ref.watch(temPermissaoProvider(Permissoes.demandasListar)) ||
        demanda != null;
    return Column(
      children: [
        if (verMunicipes) ...[
          CampoSeletor(
            rotulo: 'Munícipe (opcional)',
            placeholder: 'Vincular a um munícipe',
            valor: municipe?.nome,
            icone: Icons.person_search_rounded,
            aoTocar: () async {
              final m = await escolherMunicipe(context);
              if (m == null) return;
              final id = int.tryParse(m.id);
              if (id != null) aoMudarMunicipe((id: id, nome: m.nome));
            },
            aoLimpar: () => aoMudarMunicipe(null),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (verDemandas) ...[
          CampoSeletor(
            rotulo: 'Demanda (opcional)',
            placeholder: 'Vincular a uma demanda',
            valor: demanda?.nome,
            icone: Icons.assignment_outlined,
            aoTocar: () async {
              final d = await escolherDemanda(context);
              if (d == null) return;
              aoMudarDemanda((id: d.id, nome: d.titulo));
            },
            aoLimpar: () => aoMudarDemanda(null),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
