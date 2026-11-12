import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/mapa_logica.dart';
import '../providers/emendas_providers.dart';
import '../providers/envelopes_providers.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/painel_filtros.dart';
import '../widgets/painel_graficos.dart';
import '../widgets/painel_importacao_card.dart';
import '../widgets/sheet_emenda_form.dart';
import '../widgets/painel_kpis.dart';
import '../widgets/painel_mapa.dart';
import '../widgets/painel_prazos_card.dart';
import '../widgets/painel_radar_card.dart';

/// Painel de Emendas: filtros, indicadores, gráficos, radar e prazos.
class EmendasPainelPage extends ConsumerWidget {
  const EmendasPainelPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Emendas');
    }
    final filtro = ref.watch(painelFiltroProvider);
    final kpis = ref.watch(kpisEmendasProvider);
    final mapa = ref.watch(mapaEmendasProvider);
    final anos = ref.watch(opcoesEmendasProvider).valueOrNull?.anos ?? const [];
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.emendasCriar));
    final podeConfig = ref.watch(
      temPermissaoProvider(Permissoes.emendasConfig),
    );

    void abrirMesa(Map<String, String> q) {
      context.push(linkMesa(q, ano: filtro.ano, esfera: filtro.esfera));
    }

    Future<void> recarregar() async {
      ref.invalidate(kpisEmendasProvider);
      ref.invalidate(mapaEmendasProvider);
      ref.invalidate(radarEmendasProvider);
      ref.invalidate(importacoesEmendasProvider);
      try {
        await ref.read(kpisEmendasProvider.future);
      } catch (_) {
        // O erro aparece na própria tela.
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Emendas')),
      body: RefreshIndicator(
        onRefresh: recarregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            AppSpacing.xl,
          ),
          children: [
            Text(
              'Da solicitação à entrega: quanto tem, para onde foi e em que fase está',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            PainelFiltrosBarra(
              filtro: filtro,
              anos: anos,
              aoAlterar: (f) =>
                  ref.read(painelFiltroProvider.notifier).state = f,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (podeCriar)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          context.push('/home/emendas/destinacoes/nova'),
                      icon: const Icon(Icons.add),
                      label: const Text('Nova destinação'),
                    ),
                  ),
                if (podeCriar) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => abrirMesa(const {}),
                    icon: const Icon(Icons.view_list_outlined),
                    label: const Text('Destinações'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (podeCriar)
                    _Atalho(
                      icone: Icons.note_add_outlined,
                      rotulo: 'Nova emenda',
                      aoTocar: () async {
                        final criada = await mostrarSheetEmenda(
                          context,
                          anoInicial: filtro.ano,
                        );
                        if (criada == null || !context.mounted) return;
                        ref.invalidate(opcoesEmendasProvider);
                        context.push('/home/emendas/emendas/${criada.id}');
                      },
                    ),
                  _Atalho(
                    icone: Icons.layers_outlined,
                    rotulo: 'Emendas',
                    aoTocar: () => context.push('/home/emendas/emendas'),
                  ),
                  _Atalho(
                    icone: Icons.radar,
                    rotulo: 'Radar',
                    aoTocar: () => context.push('/home/emendas/radar'),
                  ),
                  if (podeConfig)
                    _Atalho(
                      icone: Icons.settings_outlined,
                      rotulo: 'Configurações',
                      aoTocar: () =>
                          context.push('/home/emendas/configuracoes'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ..._conteudo(context, ref, kpis, mapa, abrirMesa),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<KpisEmendas> kpis,
    AsyncValue<MapaEmendas> mapa,
    void Function(Map<String, String>) abrirMesa,
  ) {
    if (kpis.hasError && !kpis.hasValue) {
      final e = kpis.error!;
      return [
        SizedBox(
          height: 260,
          child: EstadoErroEmenda(
            mensagem: e is ErroApi ? e.mensagem : mensagemAmigavel(e),
            aoTentar: () => ref.invalidate(kpisEmendasProvider),
          ),
        ),
      ];
    }
    if (!kpis.hasValue) {
      return [
        const SizedBox(
          height: 260,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final k = kpis.value!;
    const gap = SizedBox(height: 12);
    return [
      PainelKpis(kpis: k),
      gap,
      GraficoPorArea(dados: k.porArea, aoTocar: (a) => abrirMesa({'area': a})),
      gap,
      FunilPorStatus(
        dados: k.porStatus,
        aoTocar: (s) => abrirMesa({'status': s}),
      ),
      gap,
      if (mapa.hasValue)
        PainelMapaMunicipios(
          mapa: mapa.value!,
          aoAbrirMesa: (ibge) => abrirMesa({'municipioIbge': ibge}),
        )
      else if (mapa.hasError)
        const CartaoSecao(
          titulo: 'Por município',
          child: VazioCartao('Não foi possível carregar a distribuição.'),
        )
      else
        const SizedBox(
          height: 80,
          child: Center(child: CircularProgressIndicator()),
        ),
      gap,
      const PainelRadarCard(),
      gap,
      PainelPrazosCard(prazos: k.prazosProximos),
      gap,
      const PainelImportacaoCard(),
    ];
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(
      avatar: Icon(icone, size: 18),
      label: Text(rotulo),
      onPressed: aoTocar,
    ),
  );
}
