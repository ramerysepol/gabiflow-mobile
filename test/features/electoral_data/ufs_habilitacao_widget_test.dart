import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/filtros_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/presentation/pages/seletor_eleicao_page.dart';
import 'package:gabiflow_mobile/features/electoral_data/presentation/providers/eleitoral_providers.dart';
import 'package:gabiflow_mobile/features/electoral_data/presentation/widgets/mapa_ba_widget.dart';

Widget _app(Widget filho, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(home: Scaffold(body: filho)),
);

void main() {
  testWidgets('seletor: UF com dados habilita, UF sem dados é "em breve"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const filtros = FiltrosModel(
      anos: [2026],
      ufs: ['BA', 'SP', 'RJ'],
      cargos: ['deputado_federal'],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [filtrosProvider.overrideWith((ref) async => filtros)],
        child: const MaterialApp(home: SeletorEleicaoPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('deputado_federal'));
    await tester.pumpAndSettle();

    // 24 UFs em breve (só BA, SP e RJ têm dados).
    expect(
      find.byWidgetPredicate((w) => w is Tooltip && w.message == 'Em breve'),
      findsNWidgets(24),
    );

    FilledButton continuar() => tester.widget(find.byType(FilledButton));

    await tester.tap(find.text('MT'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(continuar().onPressed, isNull, reason: 'MT está em breve');

    await tester.tap(find.text('RJ'));
    await tester.pumpAndSettle();
    expect(continuar().onPressed, isNotNull, reason: 'RJ tem dados');
  });

  testWidgets('mapa de UF desconhecida mostra aviso e não a Bahia', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const MapaBaWidget(municipios: [], maxVotos: 0), [
        ufSelecionadaProvider.overrideWithValue('XX'),
      ]),
    );
    await tester.pump();
    expect(find.text('Mapa indisponível para este estado'), findsOneWidget);
    expect(find.text('XX'), findsOneWidget);
  });

  testWidgets('mapa de UF habilitada (RJ) renderiza a malha', (tester) async {
    await tester.pumpWidget(
      _app(const MapaBaWidget(municipios: [], maxVotos: 0), [
        ufSelecionadaProvider.overrideWithValue('RJ'),
      ]),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.text('Mapa indisponível para este estado'), findsNothing);
    expect(find.byKey(const ValueKey('mapa-RJ')), findsOneWidget);
  });

  test(
    'ufsHabilitadasProvider: servidor com dados e servidor fora do ar',
    () async {
      final ok = ProviderContainer(
        overrides: [
          filtrosProvider.overrideWith(
            (ref) async => const FiltrosModel(
              anos: [],
              ufs: ['BA', 'SP', 'RJ'],
              cargos: [],
            ),
          ),
        ],
      );
      addTearDown(ok.dispose);
      expect(await ok.read(ufsHabilitadasProvider.future), {'BA', 'SP', 'RJ'});

      final fora = ProviderContainer(
        overrides: [
          filtrosProvider.overrideWith((ref) async => throw Exception('rede')),
        ],
      );
      addTearDown(fora.dispose);
      // Sem servidor e sem cache local: BA e SP.
      expect(await fora.read(ufsHabilitadasProvider.future), {'BA', 'SP'});
    },
  );
}
