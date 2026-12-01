import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/data/datasources/central_remote_datasource.dart';
import 'package:gabiflow_mobile/features/whatsapp/data/models/central_models.dart';
import 'package:gabiflow_mobile/features/whatsapp/presentation/providers/central_providers.dart';
import 'package:gabiflow_mobile/features/whatsapp/presentation/widgets/tags_editor_sheet.dart';

class _FakeDs implements CentralRemoteDataSource {
  List<String>? enviado;

  @override
  Future<List<String>> etiquetasDaConversa(int id) async => [
    'Física:#10b981',
    'Antiga',
  ];

  @override
  Future<void> atualizarEtiquetasConversa(int id, List<String> e) async {
    enviado = e;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('editor marca por chave, mostra orfa e salva sem a desmarcada', (
    tester,
  ) async {
    final ds = _FakeDs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          centralDataSourceProvider.overrideWithValue(ds),
          etiquetasCatalogoProvider.overrideWith(
            (ref) async => const [
              Etiqueta(id: 1, nome: 'Física', cor: '#10b981'),
              Etiqueta(id: 2, nome: 'Correios', cor: '#3b82f6'),
            ],
          ),
        ],
        child: const MaterialApp(home: TagsEditorSheet(conversationId: 7)),
      ),
    );
    await tester.pumpAndSettle();

    bool marcada(String nome) => tester
        .widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, nome),
        )
        .value!;

    expect(marcada('Física'), isTrue);
    expect(marcada('Antiga'), isTrue);
    expect(marcada('Correios'), isFalse);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Física'));
    await tester.pump();
    expect(marcada('Física'), isFalse);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(ds.enviado, ['Antiga']);
  });
}
