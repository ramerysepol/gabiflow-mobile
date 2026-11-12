import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/campanha_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/campanha_card.dart';
import '../widgets/gestao_comuns.dart';

/// Historico de campanhas (web: /dashboard/whatsapp/campanhas + envio-massa).
class CampanhasListaPage extends ConsumerWidget {
  const CampanhasListaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pode = ref.watch(
      temAlgumaPermissaoProvider(const <String>[
        PermissoesGestao.campanhas,
        PermissoesGestao.envioMassa,
      ]),
    );
    if (!pode) return const SemPermissao(titulo: 'Campanhas');

    final filtro = ref.watch(filtroStatusCampanhaProvider);
    final async = ref.watch(campanhasProvider);
    final podeCriar = ref.watch(
      temPermissaoProvider(PermissoesGestao.envioMassa),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Campanhas')),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push('/home/whatsapp-gestao/campanhas/nova');
                ref.invalidate(campanhasProvider);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova campanha'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(campanhasProvider);
          await ref
              .read(campanhasProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            96,
          ),
          children: [
            ChipsEscolha<String?>(
              valores: const <String?>[null, ...statusCampanhaFiltro],
              atual: filtro,
              rotulo: (s) => s == null ? 'Todas' : rotuloStatusCampanha(s),
              onMudou: (s) {
                ref.read(filtroStatusCampanhaProvider.notifier).state = s;
                ref.read(limiteCampanhasProvider.notifier).state = 30;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            ...async.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SizedBox(
                  height: 260,
                  child: ErroCarregar(
                    erro: e,
                    onTentar: () => ref.invalidate(campanhasProvider),
                  ),
                ),
              ],
              data: (p) => p.itens.isEmpty
                  ? [const SemDados('Nenhuma campanha encontrada.')]
                  : [
                      for (final c in p.itens)
                        CampanhaCard(
                          campanha: c,
                          onTap: () async {
                            await context.push(
                              '/home/whatsapp-gestao/campanhas/${c.id}',
                            );
                            ref.invalidate(campanhasProvider);
                          },
                        ),
                      if (p.temMais)
                        TextButton(
                          onPressed: () =>
                              ref
                                      .read(limiteCampanhasProvider.notifier)
                                      .state +=
                                  30,
                          child: Text(
                            'Carregar mais (${p.itens.length} de ${p.total})',
                          ),
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}
