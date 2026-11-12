import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/eleitoral_providers.dart';
import 'erro_inline.dart';
import 'numero_formatado.dart';

class BuscaCandidatoSheet extends ConsumerStatefulWidget {
  const BuscaCandidatoSheet({super.key});

  @override
  ConsumerState<BuscaCandidatoSheet> createState() =>
      BuscaCandidatoSheetState();
}

class BuscaCandidatoSheetState extends ConsumerState<BuscaCandidatoSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (value == _ctrl.text) {
        ref.read(comparacaoSearchProvider.notifier).state = value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final asyncData = ref.watch(comparacaoCandidatoBuscaProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (ctx, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  'Buscar Candidato',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Nome ou partido...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: _onSearch,
                ),
              ),
              Expanded(
                child: asyncData.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => ErroInline(
                    mensagem: 'Não foi possível buscar candidatos',
                    onRetry: () =>
                        ref.invalidate(comparacaoCandidatoBuscaProvider),
                  ),
                  data: (page) {
                    if (page.items.isEmpty && _ctrl.text.isNotEmpty) {
                      return const Center(
                        child: Text('Nenhum candidato encontrado'),
                      );
                    }
                    if (_ctrl.text.isEmpty) {
                      return const Center(child: Text('Digite para buscar'));
                    }
                    return ListView.separated(
                      controller: scrollCtrl,
                      itemCount: page.items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final c = page.items[i];
                        return ListTile(
                          title: Text(c.nomeUrna),
                          subtitle: Text(
                            '${c.siglaPartido} · ${formatarVotos(c.votosTotal)} votos',
                          ),
                          onTap: () => Navigator.of(ctx).pop(c),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
