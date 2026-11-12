import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/partido_detalhe_model.dart';
import '../providers/coligacoes_providers.dart';
import 'detalhe_comuns.dart';
import 'detalhe_listas_tabs.dart';
import 'detalhe_sheet_scaffold.dart';
import 'erro_inline.dart';

/// Abre o detalhe de um partido (drilldown dos rankings e da análise).
/// [municipio] pré-seleciona o filtro (herdado do ranking).
void showPartidoDetalheSheet(
  BuildContext context,
  String sigla, {
  MunicipioSel? municipio,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        PartidoDetalheSheet(sigla: sigla, municipioInicial: municipio),
  );
}

class PartidoDetalheSheet extends ConsumerStatefulWidget {
  const PartidoDetalheSheet({
    super.key,
    required this.sigla,
    this.municipioInicial,
  });

  final String sigla;
  final MunicipioSel? municipioInicial;

  @override
  ConsumerState<PartidoDetalheSheet> createState() =>
      _PartidoDetalheSheetState();
}

class _PartidoDetalheSheetState extends ConsumerState<PartidoDetalheSheet> {
  late MunicipioSel? _municipio = widget.municipioInicial;

  DetalheKey get _key => DetalheKey(widget.sigla, _municipio?.id ?? '');

  @override
  Widget build(BuildContext context) {
    return DetalheSheetScaffold(
      municipio: _municipio,
      onMunicipio: (m) => setState(() => _municipio = m),
      estatisticas: (_) => _Estatisticas(chave: _key),
      candidatos: (_) => DetalheCandidatosTab(
        async: ref.watch(partidoListasProvider(_key)),
        onRetry: () => ref.invalidate(partidoListasProvider(_key)),
      ),
      municipios: (_) => DetalheMunicipiosTab(
        async: ref.watch(partidoListasProvider(_key)),
        onRetry: () => ref.invalidate(partidoListasProvider(_key)),
      ),
    );
  }
}

class _Estatisticas extends ConsumerWidget {
  const _Estatisticas({required this.chave});

  final DetalheKey chave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(partidoDetalheProvider(chave));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErroInline(
        mensagem: 'Não foi possível carregar o partido',
        onRetry: () => ref.invalidate(partidoDetalheProvider(chave)),
      ),
      data: (p) => _Corpo(p: p),
    );
  }
}

class _Corpo extends StatelessWidget {
  const _Corpo({required this.p});

  final PartidoDetalheModel p;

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
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                p.numeroPartido ??
                    p.sigla.substring(0, p.sigla.length.clamp(0, 2)),
                style: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.sigla,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    p.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DetalheKpis(
          votos: p.votos,
          candidatos: p.candidatos,
          eleitos: p.eleitos,
          suplentes: p.suplentes,
        ),
        const SizedBox(height: 14),
        if (p.generoMasculino + p.generoFeminino > 0) ...[
          const DetalheRotuloSecao('Gênero'),
          const SizedBox(height: 6),
          DetalheGeneroBar(
            masculino: p.generoMasculino,
            feminino: p.generoFeminino,
          ),
          const SizedBox(height: 14),
        ],
        if (p.topCandidatos.isNotEmpty) ...[
          const DetalheRotuloSecao('Principais candidatos'),
          const SizedBox(height: 6),
          for (final c in p.topCandidatos) DetalheCandidatoTile(candidato: c),
          const SizedBox(height: 10),
        ],
        if (p.topMunicipios.isNotEmpty) ...[
          const DetalheRotuloSecao('Municípios com mais votos'),
          const SizedBox(height: 8),
          DetalheMunicipiosBars(municipios: p.topMunicipios),
        ],
      ],
    );
  }
}
