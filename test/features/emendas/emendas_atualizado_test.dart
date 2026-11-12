import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/envelope_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/painel_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/presentation/providers/destinacao_detalhe_provider.dart';
import 'package:gabiflow_mobile/features/emendas/presentation/providers/emendas_atualizado.dart';
import 'package:gabiflow_mobile/features/emendas/presentation/providers/emendas_providers.dart';
import 'package:gabiflow_mobile/features/emendas/presentation/providers/envelopes_providers.dart';

void main() {
  test('uma escrita invalida lista, KPIs, mapa e envelopes (item 5)', () async {
    var kpis = 0, mapa = 0, lista = 0, envelope = 0, opcoes = 0;
    final c = ProviderContainer(
      overrides: [
        kpisEmendasProvider.overrideWith((ref) async {
          kpis++;
          return const KpisEmendas();
        }),
        mapaEmendasProvider.overrideWith((ref) async {
          mapa++;
          return const MapaEmendas();
        }),
        opcoesEmendasProvider.overrideWith((ref) async {
          opcoes++;
          return const OpcoesEmendas();
        }),
        listaEmendasProvider.overrideWith((ref) async {
          lista++;
          return const ListaEmendasResultado();
        }),
        destinacaoDetalheProvider.overrideWith((ref, id) async {
          envelope++;
          throw StateError('sem dados');
        }),
      ],
    );
    addTearDown(c.dispose);
    for (final p in [
      kpisEmendasProvider,
      mapaEmendasProvider,
      opcoesEmendasProvider,
      listaEmendasProvider,
    ]) {
      c.listen(p, (_, __) {});
    }
    c.listen(destinacaoDetalheProvider(1), (_, __) {});
    await Future<void>.delayed(Duration.zero);
    expect([kpis, mapa, opcoes, lista, envelope], [1, 1, 1, 1, 1]);

    emendasAtualizadoNoContainer(c);
    await Future<void>.delayed(Duration.zero);
    expect([kpis, mapa, opcoes, lista, envelope], [2, 2, 2, 2, 2]);
  });
}
