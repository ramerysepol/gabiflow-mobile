import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/demanda_remote_datasource.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_extras.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/presentation/pages/demanda_nova_page.dart';
import 'package:gabiflow_mobile/features/demands/presentation/providers/demanda_providers.dart';

class _FakeDs implements DemandaRemoteDataSource {
  String? textoEnviado;

  @override
  Future<DemandaOpcoes> opcoes() async => DemandaOpcoes.fromJson({});

  @override
  Future<DemandaConfig> config() async => const DemandaConfig();

  @override
  Future<DemandaSugestaoIa> sugerirIa({
    String? texto,
    int? conversationId,
    int? eleitorId,
  }) async {
    textoEnviado = texto;
    return const DemandaSugestaoIa(
      titulo: 'Cirurgia de catarata',
      resumo: 'Resumo reescrito pela IA.',
      area: 'saude',
      prioridade: 'alta',
      orgaoSugerido: DemandaOrgao(id: 3, nome: 'Secretaria de Saúde'),
    );
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<_FakeDs> _abrir(WidgetTester tester, {String? textoInicial}) async {
  tester.view.physicalSize = const Size(390 * 3, 900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final ds = _FakeDs();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [demandaDataSourceProvider.overrideWithValue(ds)],
      child: MaterialApp(home: DemandaNovaPage(textoInicial: textoInicial)),
    ),
  );
  await tester.pumpAndSettle();
  return ds;
}

void main() {
  testWidgets(
    'a IA preenche título e tipo mas não sobrescreve o texto digitado',
    (tester) async {
      final ds = await _abrir(tester);
      const digitado = 'Paciente aguarda cirurgia há oito meses.';
      await tester.enterText(
        find.widgetWithText(TextFormField, 'O que o munícipe precisa?'),
        digitado,
      );
      await tester.tap(find.text('Preencher com IA'));
      await tester.pumpAndSettle();

      expect(ds.textoEnviado, digitado);
      final campo = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'O que o munícipe precisa?'),
      );
      expect(campo.controller!.text, digitado);
      expect(find.text('Cirurgia de catarata'), findsOneWidget);
      expect(find.text('sugerido pela IA'), findsOneWidget);
      expect(find.text('Resumo reescrito pela IA.'), findsNothing);
    },
  );

  testWidgets('texto do chat entra no campo único e o botão fica fixo', (
    tester,
  ) async {
    await _abrir(tester, textoInicial: 'Preciso de uma cesta básica');
    expect(find.text('Preciso de uma cesta básica'), findsOneWidget);
    expect(find.text('Criar demanda'), findsOneWidget);
    expect(find.text('Mais detalhes'), findsOneWidget);
    expect(
      find.text('Prioridade média · Presencial · Sem órgão · Prazo padrão'),
      findsOneWidget,
    );
    // Sem a caixa "Assistente" separada.
    expect(find.text('Assistente'), findsNothing);
  });
}
