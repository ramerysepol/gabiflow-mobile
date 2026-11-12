import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/estatisticas_local.dart';
import '../providers/constituent_provider.dart';
import '../providers/ferramentas_provider.dart';
import '../widgets/estatisticas/grafico_barras.dart';
import '../widgets/estatisticas/totais_municipes.dart';

/// Totais, distribuição por nível de apoio e estados → cidades → bairros.
class EstatisticasMunicipesPage extends ConsumerStatefulWidget {
  const EstatisticasMunicipesPage({super.key});

  @override
  ConsumerState<EstatisticasMunicipesPage> createState() => _EstadoPagina();
}

class _EstadoPagina extends ConsumerState<EstatisticasMunicipesPage> {
  String? _estado;
  String? _cidade;

  void _voltar() {
    if (_cidade != null) {
      setState(() => _cidade = null);
    } else if (_estado != null) {
      setState(() => _estado = null);
    } else {
      context.pop();
    }
  }

  void _abrir(EstatisticaLocal e, ItemEstatistica i) {
    if (!i.detalhavel) return;
    setState(() {
      switch (e.nivel) {
        case NivelEstatistica.estados:
          _estado = i.rotulo;
        case NivelEstatistica.cidades:
          _cidade = i.rotulo;
        case NivelEstatistica.bairros:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final local = ref.watch(
      estatisticasLocalProvider((estado: _estado, cidade: _cidade)),
    );
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: _estado == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Estatísticas'),
          leading: BackButton(onPressed: _voltar),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (_estado == null) ...[
              const TotaisMunicipes(),
              const SizedBox(height: AppSpacing.lg),
              const DistribuicaoApoio(),
              const SizedBox(height: AppSpacing.lg),
            ],
            Text(
              _cidade != null
                  ? 'Bairros de $_cidade'
                  : _estado != null
                  ? 'Cidades de $_estado'
                  : 'Estados',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            local.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Column(
                children: [
                  Text(
                    mensagemAmigavelMunicipe(e),
                    style: TextStyle(color: cs.error),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(estatisticasLocalProvider),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
              data: (e) => e.itens.isEmpty
                  ? const Text('Sem dados para exibir.')
                  : Column(
                      children: [
                        GraficoBarras(itens: itensDoGrafico(e.itens)),
                        const SizedBox(height: AppSpacing.sm),
                        for (final i in e.itens)
                          ListTile(
                            dense: true,
                            title: Text(i.rotulo),
                            trailing: Text(
                              '${i.quantidade} munícipe${i.quantidade == 1 ? '' : 's'}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                            onTap:
                                e.nivel == NivelEstatistica.bairros ||
                                    !i.detalhavel
                                ? null
                                : () => _abrir(e, i),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
