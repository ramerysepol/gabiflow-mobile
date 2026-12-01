import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/auth/modulos.dart';
import 'package:gabiflow_mobile/core/auth/permissoes.dart';
import 'package:gabiflow_mobile/features/agenda/presentation/providers/eventos_vinculados_providers.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/demanda_remote_datasource.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_extras.dart';
import 'package:gabiflow_mobile/features/demands/data/models/documento_model.dart';
import 'package:gabiflow_mobile/features/demands/presentation/pages/demanda_detalhe_page.dart';
import 'package:gabiflow_mobile/features/demands/presentation/providers/demanda_providers.dart';
import 'package:gabiflow_mobile/features/demands/presentation/providers/documentos_providers.dart';
import 'package:gabiflow_mobile/features/demands/presentation/providers/emenda_demanda_providers.dart';

import '_demanda_fabrica.dart';

class _FakeDs implements DemandaRemoteDataSource {
  @override
  Future<DemandaOpcoes> opcoes() async => DemandaOpcoes.fromJson({});

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _abrir(
  WidgetTester tester, {
  required Set<String> permissoes,
  Set<String> modulosOff = const {},
}) async {
  tester.view.physicalSize = const Size(390 * 3, 1500 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final demanda = demandaDeTeste();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demandaDetalheProvider.overrideWith((ref, id) async => demanda),
        demandaDataSourceProvider.overrideWithValue(_FakeDs()),
        temPermissaoProvider.overrideWith((ref, p) => permissoes.contains(p)),
        moduloHabilitadoProvider.overrideWith(
          (ref, m) => !modulosOff.contains(m),
        ),
        documentosDaDemandaProvider.overrideWith(
          (ref, id) async => const <DocumentoResumo>[],
        ),
        destinacoesDaDemandaProvider.overrideWith((ref, id) async => const []),
        eventosDaDemandaProvider.overrideWith((ref, id) async => const []),
      ],
      child: const MaterialApp(home: DemandaDetalhePage(id: 14)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final tudo = {
    Permissoes.demandasStatus,
    Permissoes.demandasEditar,
    Permissoes.documentosGerar,
    Permissoes.documentosCriar,
    Permissoes.agendaCriar,
  };

  testWidgets(
    'título na barra e pedido logo abaixo do cabeçalho, acima das ações',
    (tester) async {
      await _abrir(tester, permissoes: tudo);

      // Título da demanda na AppBar (não o protocolo).
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Cirurgia de catarata'),
        ),
        findsOneWidget,
      );
      final pedido = tester.getTopLeft(find.textContaining('Paciente aguarda'));
      final mudar = tester.getTopLeft(find.text('Mudar status'));
      final cabecalho = tester.getTopLeft(find.text('Maria Souza'));
      expect(pedido.dy, greaterThan(cabecalho.dy));
      expect(pedido.dy, lessThan(mudar.dy));
      expect(find.text('PEDIDO'), findsOneWidget);
      expect(find.textContaining('Protocolo 20261130000014'), findsOneWidget);
    },
  );

  testWidgets('Gerar ofício e Encaminhar ao órgão aparecem com permissão', (
    tester,
  ) async {
    await _abrir(tester, permissoes: tudo);
    for (final r in [
      'Mudar status',
      'Atribuir',
      'Encaminhar ao órgão',
      'Retornar ao munícipe',
      'Gerar ofício',
      'Anexar',
      'Agendar',
    ]) {
      expect(find.text(r), findsOneWidget, reason: r);
    }
    // O menu ⋮ não repete "Gerar ofício".
    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    expect(find.text('Gerar ofício'), findsOneWidget);
    expect(find.text('Gerar ofício / documento'), findsNothing);
  });

  testWidgets('sem permissão de documento e de status as ações somem', (
    tester,
  ) async {
    await _abrir(
      tester,
      permissoes: {Permissoes.demandasEditar},
      modulosOff: {Modulos.eventos},
    );
    expect(find.text('Gerar ofício'), findsNothing);
    expect(find.text('Encaminhar ao órgão'), findsNothing);
    expect(find.text('Mudar status'), findsNothing);
    expect(find.text('Agendar'), findsNothing);
    expect(find.text('Anexar'), findsOneWidget);
  });

  testWidgets('seções recolhíveis com resumo; nada de funcionalidade some', (
    tester,
  ) async {
    await _abrir(tester, permissoes: tudo);
    expect(find.text('Órgão e encaminhamentos'), findsOneWidget);
    expect(find.text('Anexos'), findsOneWidget);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Nenhum anexo'), findsOneWidget);
  });
}
