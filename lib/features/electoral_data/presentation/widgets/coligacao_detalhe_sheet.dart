import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/coligacao_detalhe_model.dart';
import '../providers/coligacoes_providers.dart';
import 'detalhe_comuns.dart';
import 'detalhe_listas_tabs.dart';
import 'detalhe_sheet_scaffold.dart';
import 'erro_inline.dart';

/// Abre o detalhe de uma coligação (drilldown do ranking de coligações).
/// [municipio] pré-seleciona o filtro (herdado do ranking).
void showColigacaoDetalheSheet(
  BuildContext context,
  String nome, {
  MunicipioSel? municipio,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        ColigacaoDetalheSheet(nome: nome, municipioInicial: municipio),
  );
}

class ColigacaoDetalheSheet extends ConsumerStatefulWidget {
  const ColigacaoDetalheSheet({
    super.key,
    required this.nome,
    this.municipioInicial,
  });

  final String nome;
  final MunicipioSel? municipioInicial;

  @override
  ConsumerState<ColigacaoDetalheSheet> createState() =>
      _ColigacaoDetalheSheetState();
}

class _ColigacaoDetalheSheetState extends ConsumerState<ColigacaoDetalheSheet> {
  late MunicipioSel? _municipio = widget.municipioInicial;

  DetalheKey get _key => DetalheKey(widget.nome, _municipio?.id ?? '');

  @override
  Widget build(BuildContext context) {
    return DetalheSheetScaffold(
      municipio: _municipio,
      onMunicipio: (m) => setState(() => _municipio = m),
      estatisticas: (_) => _Estatisticas(chave: _key),
      candidatos: (_) => DetalheCandidatosTab(
        async: ref.watch(coligacaoListasProvider(_key)),
        onRetry: () => ref.invalidate(coligacaoListasProvider(_key)),
        mostrarPartido: true,
      ),
      municipios: (_) => DetalheMunicipiosTab(
        async: ref.watch(coligacaoListasProvider(_key)),
        onRetry: () => ref.invalidate(coligacaoListasProvider(_key)),
      ),
    );
  }
}

class _Estatisticas extends ConsumerWidget {
  const _Estatisticas({required this.chave});

  final DetalheKey chave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(coligacaoDetalheProvider(chave));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErroInline(
        mensagem: 'Não foi possível carregar a coligação',
        onRetry: () => ref.invalidate(coligacaoDetalheProvider(chave)),
      ),
      data: (c) => _Corpo(c: c),
    );
  }
}

class _Corpo extends StatelessWidget {
  const _Corpo({required this.c});

  final ColigacaoDetalheModel c;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.handshake_outlined,
                color: cs.onTertiaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${c.partidos.length} partido${c.partidos.length > 1 ? 's' : ''}',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final sigla in c.partidos)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  sigla,
                  style: tt.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        DetalheKpis(
          votos: c.votos,
          candidatos: c.candidatos,
          eleitos: c.eleitos,
          suplentes: c.suplentes,
        ),
        const SizedBox(height: 14),
        if (c.generoMasculino + c.generoFeminino > 0) ...[
          const DetalheRotuloSecao('Gênero'),
          const SizedBox(height: 6),
          DetalheGeneroBar(
            masculino: c.generoMasculino,
            feminino: c.generoFeminino,
          ),
          const SizedBox(height: 14),
        ],
        if (c.topCandidatos.isNotEmpty) ...[
          const DetalheRotuloSecao('Principais candidatos'),
          const SizedBox(height: 6),
          for (final k in c.topCandidatos)
            DetalheCandidatoTile(candidato: k, mostrarPartido: true),
          const SizedBox(height: 10),
        ],
        if (c.topMunicipios.isNotEmpty) ...[
          const DetalheRotuloSecao('Municípios com mais votos'),
          const SizedBox(height: 8),
          DetalheMunicipiosBars(municipios: c.topMunicipios),
        ],
      ],
    );
  }
}
