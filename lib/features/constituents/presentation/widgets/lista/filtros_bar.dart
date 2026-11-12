import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_filters.dart';
import '../../../domain/aniversario_filtro.dart';
import '../../../domain/nivel_apoio.dart';
import '../../providers/constituent_provider.dart';
import 'envio_whatsapp_lista.dart';
import 'filtros_sheet.dart';
import 'folha_aniversario.dart';

/// Faixa horizontal: botão de filtros, envio em massa e chips dos filtros
/// ativos (toque remove).
class FiltrosBar extends ConsumerWidget {
  const FiltrosBar({super.key, required this.filters, required this.onChanged});

  final ConstituentFilters filters;
  final ValueChanged<ConstituentFilters> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facets = ref.watch(constituentFacetsProvider).valueOrNull;
    final f = filters;
    final chips = <Widget>[
      if (f.cidade != null)
        _remover(
          Icons.location_city_rounded,
          f.cidade!,
          () => onChanged(f.copyWith(cidade: null)),
        ),
      if (f.estado != null)
        _remover(
          Icons.map_outlined,
          f.estado!,
          () => onChanged(f.copyWith(estado: null)),
        ),
      if (f.bairro != null)
        _remover(
          Icons.holiday_village_outlined,
          f.bairro!,
          () => onChanged(f.copyWith(bairro: null)),
        ),
      if (f.nivelApoio != null)
        _remover(
          Icons.favorite_rounded,
          rotuloNivelApoio(f.nivelApoio),
          () => onChanged(f.copyWith(nivelApoio: null)),
        ),
      if (f.voluntarios)
        _remover(
          Icons.volunteer_activism_rounded,
          'Voluntários',
          () => onChanged(f.copyWith(voluntarios: false)),
        ),
      if (f.apenasCelularValido)
        _remover(
          Icons.smartphone_rounded,
          'Celular válido',
          () => onChanged(f.copyWith(apenasCelularValido: false)),
        ),
      if (f.representanteId != null)
        _remover(
          Icons.groups_rounded,
          f.representanteNome ?? 'Representante',
          () => onChanged(
            f.copyWith(representanteId: null, representanteNome: null),
          ),
        ),
      if (f.tags.isNotEmpty)
        _remover(
          Icons.sell_outlined,
          f.tags.join(', '),
          () => onChanged(f.copyWith(tags: const [])),
        ),
      if (f.whatsappBloqueado != null)
        _remover(
          Icons.block_rounded,
          f.whatsappBloqueado! ? 'WhatsApp bloqueado' : 'WhatsApp liberado',
          () => onChanged(f.copyWith(whatsappBloqueado: null)),
        ),
      if (f.ordenarPor != null)
        _remover(
          Icons.sort_rounded,
          '${rotuloCampoOrdenacao(f.ordenarPor!)} ${f.ordemDescendente ? '↓' : '↑'}',
          () =>
              onChanged(f.copyWith(ordenarPor: null, ordemDescendente: false)),
        ),
    ];

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 4, AppSpacing.md, 4),
        children: [
          ChipFiltro(
            icon: Icons.tune_rounded,
            label: f.quantidadeAtivos > 0
                ? 'Filtros (${f.quantidadeAtivos})'
                : 'Filtros',
            ativo: f.quantidadeAtivos > 0,
            onTap: () async {
              final novo = await abrirFiltrosMunicipes(context, f);
              if (novo != null) onChanged(novo);
            },
          ),
          // Envio de WhatsApp em massa (respeita filtros ativos). Some por
          // completo sem a permissão de disparo.
          SePodeVer(
            permissao: Permissoes.whatsappEnvioMassa,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: AppSpacing.sm),
                ChipFiltro(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  ativo: false,
                  onTap: () => abrirEnvioWhatsapp(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ChipFiltro(
            icon: Icons.cake_rounded,
            label: rotuloChipAniversario(f),
            ativo: temFiltroAniversario(f),
            onTap: () async {
              final novo = await abrirFolhaAniversario(
                context,
                f,
                aniversariantesHoje: facets?.aniversariantesHoje,
              );
              if (novo != null) onChanged(novo);
            },
            trailing: temFiltroAniversario(f) ? Icons.close_rounded : null,
            onTrailingTap: () => onChanged(semAniversario(f)),
            trailingTooltip: 'Limpar aniversário',
          ),
          for (final c in chips) ...[const SizedBox(width: AppSpacing.sm), c],
        ],
      ),
    );
  }

  Widget _remover(IconData icone, String rotulo, VoidCallback onTap) =>
      ChipFiltro(
        icon: icone,
        label: rotulo,
        ativo: true,
        onTap: onTap,
        trailing: Icons.close_rounded,
      );
}

class ChipFiltro extends StatelessWidget {
  const ChipFiltro({
    super.key,
    required this.icon,
    required this.label,
    required this.ativo,
    required this.onTap,
    this.trailing,
    this.onTrailingTap,
    this.trailingTooltip,
  });

  final IconData icon;
  final String label;
  final bool ativo;
  final VoidCallback onTap;
  final IconData? trailing;

  /// Toque só no ícone final (ex.: limpar), separado do toque no chip.
  final VoidCallback? onTrailingTap;
  final String? trailingTooltip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = ativo ? cs.onPrimaryContainer : cs.onSurfaceVariant;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: ativo ? cs.primaryContainer : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ativo
                ? cs.primary.withValues(alpha: 0.4)
                : cs.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: cor),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: cor,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 2),
              if (onTrailingTap != null)
                InkResponse(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTrailingTap!();
                  },
                  radius: 18,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      trailing,
                      size: 15,
                      color: cor,
                      semanticLabel: trailingTooltip,
                    ),
                  ),
                )
              else
                Icon(trailing, size: 13, color: cor),
            ],
          ],
        ),
      ),
    );
  }
}
