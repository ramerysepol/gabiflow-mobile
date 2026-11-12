import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/acesso_rapido_selecao.dart';
import '../providers/acesso_rapido_provider.dart';
import 'personalizar_itens.dart';

/// Abre a folha do lapis. Altura controlada (92% da tela, dentro da area
/// segura) e rolavel; fechar arrastando para baixo nao perde nada, pois cada
/// mudanca ja foi gravada.
Future<void> abrirPersonalizarAcessoRapido(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      enableDrag: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      builder: (_) => const PersonalizarAcessoRapido(),
    );

/// Folha "Personalizar acesso rápido": cada toque ("–", "+", reordenar,
/// restaurar) e' aplicado e salvo NA HORA; "Concluir" so fecha a folha.
class PersonalizarAcessoRapido extends ConsumerWidget {
  const PersonalizarAcessoRapido({super.key});

  Future<void> _aplicar(WidgetRef ref, List<String> novos) {
    final secoes = ref.read(secoesAcessoRapidoProvider);
    final salvos = ref.read(acessoRapidoProvider).ids;
    return ref
        .read(acessoRapidoProvider.notifier)
        .salvar(comOcultos(novos, idsOcultos(salvos, secoes)));
  }

  Future<void> _restaurar(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar padrão?'),
        content: const Text(
          'O Acesso rápido volta aos atalhos originais. Isso não apaga nada '
          'dos Módulos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(acessoRapidoProvider.notifier).salvar(null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secoes = ref.watch(secoesAcessoRapidoProvider);
    final salvos = ref.watch(acessoRapidoProvider).ids;
    final escolhidos = [for (final a in atalhosEfetivos(salvos, secoes)) a.id];
    final indice = {
      for (final s in secoes)
        for (final a in s.itens) a.id: a,
    };
    final cheio = atingiuLimite(escolhidos);
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Personalizar acesso rápido',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Chip(
                label: Text('${escolhidos.length} de $limiteAcessoRapido'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: TextButton(
              onPressed: () => _restaurar(context, ref),
              child: const Text('Restaurar padrão'),
            ),
          ),
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              const TituloSecaoPersonalizar(
                'ESCOLHIDOS (arraste para reordenar)',
              ),
              if (escolhidos.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text('Nenhum atalho. Adicione abaixo.'),
                  ),
                ),
              SliverReorderableList(
                itemCount: escolhidos.length,
                proxyDecorator: decoradorProxyComMaterial,
                onReorderItem: (a, b) =>
                    _aplicar(ref, reordenarAtalhos(escolhidos, a, b)),
                itemBuilder: (context, i) {
                  final a = indice[escolhidos[i]]!;
                  return ItemEscolhido(
                    key: ValueKey(a.id),
                    atalho: a,
                    indice: i,
                    aoRemover: () =>
                        _aplicar(ref, removerAtalho(escolhidos, a.id)),
                  );
                },
              ),
              for (final s in secoes) ...[
                TituloSecaoPersonalizar(s.titulo),
                if (cheio && s == secoes.first)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: Text(
                        'Limite de $limiteAcessoRapido atalhos',
                        style: TextStyle(color: cs.error, fontSize: 12),
                      ),
                    ),
                  ),
                SliverList.builder(
                  itemCount: s.itens.length,
                  itemBuilder: (context, i) {
                    final a = s.itens[i];
                    return ItemDisponivel(
                      atalho: a,
                      jaEscolhido: escolhidos.contains(a.id),
                      bloqueado: !escolhidos.contains(a.id) && cheio,
                      aoAdicionar: () =>
                          _aplicar(ref, adicionarAtalho(escolhidos, a.id)),
                    );
                  },
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
        // Fixo no rodape, acima da area segura (barra de gestos do aparelho).
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Concluir'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
