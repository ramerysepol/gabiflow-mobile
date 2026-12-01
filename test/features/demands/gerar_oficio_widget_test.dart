import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/documentos_datasource.dart';
import 'package:gabiflow_mobile/features/demands/data/models/documento_model.dart';
import 'package:gabiflow_mobile/features/demands/presentation/providers/documentos_providers.dart';
import 'package:gabiflow_mobile/features/demands/presentation/widgets/demanda_documento_sheet.dart';

import '_demanda_fabrica.dart';

class _FakeDocs implements DocumentosDataSource {
  Map<String, dynamic>? corpoGerar;
  Map<String, dynamic>? corpoSalvar;

  @override
  Future<DocumentoGerado> gerar(Map<String, dynamic> corpo) async {
    corpoGerar = corpo;
    return DocumentoGerado.fromJson({
      'conteudo': '<p>Senhor Secretário,</p><p>Solicito agilidade.</p>',
      'texto': 'Senhor Secretário,\n\nSolicito agilidade.',
      'html': '<html><body><p>Senhor Secretário,</p></body></html>',
      'titulo_sugerido': 'Cirurgia de catarata',
      'tipo': 'oficio',
      'numero_documento': '012/2026',
      'destinatario': {'instituicao': 'Secretaria de Saúde'},
    });
  }

  @override
  Future<DocumentoSalvo> salvar(Map<String, dynamic> corpo) async {
    corpoSalvar = corpo;
    return const DocumentoSalvo(id: 77, numero: '012/2026');
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<_FakeDocs> _abrir(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final fake = _FakeDocs();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [documentosDataSourceProvider.overrideWithValue(fake)],
      child: MaterialApp(
        home: DemandaDocumentoSheet(demanda: demandaDeTeste()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  testWidgets(
    'passo 1 vem preenchido e o corpo enviado leva pedido, sem rótulos',
    (tester) async {
      final fake = await _abrir(tester);
      expect(find.text('Passo 1 de 2'), findsOneWidget);
      // Assunto = título puro, destinatário = órgão, pedido = pedidoLimpo.
      expect(find.text('Cirurgia de catarata'), findsOneWidget);
      expect(find.text('Secretaria de Saúde'), findsOneWidget);
      expect(
        find.text('Agilizar a marcação da cirurgia de catarata.'),
        findsOneWidget,
      );
      expect(find.textContaining('(Demanda'), findsNothing);
      expect(find.textContaining('Não vão para o ofício'), findsOneWidget);

      await tester.tap(find.text('Gerar com IA'));
      await tester.pumpAndSettle();

      final c = fake.corpoGerar!;
      expect(c['pedido'], 'Agilizar a marcação da cirurgia de catarata.');
      expect(c['subject'], 'Cirurgia de catarata');
      expect(c['recipientInstitution'], 'Secretaria de Saúde');
      expect(c['demandId'], 14);
      expect(c.containsKey('aiContext'), isFalse);
      expect(c.toString(), isNot(contains('Solicitante:')));
      expect(c.toString(), isNot(contains('Prioridade:')));
      expect(c.toString(), isNot(contains('Demanda nº')));
    },
  );

  testWidgets('passo 2 mostra texto limpo e salvar manda texto puro', (
    tester,
  ) async {
    final fake = await _abrir(tester);
    await tester.tap(find.text('Gerar com IA'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 2 de 2'), findsOneWidget);
    expect(find.text('OFÍCIO Nº 012/2026'), findsOneWidget);
    expect(find.textContaining('<p>'), findsNothing);
    expect(find.textContaining('Solicito agilidade.'), findsOneWidget);
    expect(find.text('Abrir PDF'), findsOneWidget);

    expect(
      tester.widget<TextField>(find.byType(TextField)).textAlign,
      TextAlign.justify,
    );
    await tester.enterText(
      find.byType(TextField),
      'Senhor Secretário,\n\nSolicito urgência.',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final s = fake.corpoSalvar!;
    expect(s['conteudo'], 'Senhor Secretário,\n\nSolicito urgência.');
    expect(s['conteudo'], isNot(contains('<')));
    expect(s['html'], contains('<html>'));
    expect(s['fromDemand'], true);
    expect(s['demandId'], 14);
    expect(find.text('Documento salvo'), findsWidgets);
  });
}
