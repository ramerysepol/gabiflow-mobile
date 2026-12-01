import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/documentos/presentation/widgets/blocos_texto.dart';
import 'package:gabiflow_mobile/features/documentos/presentation/widgets/folha_documento.dart';

void main() {
  test('separa parágrafos, linhas curtas e itens', () {
    final b = separarBlocos(
      'Senhor Secretário,\n\n'
      'Venho por meio deste solicitar providências urgentes quanto ao tema em questão, conforme exposto.\n\n'
      '- Primeiro item\n- Segundo item\n\n'
      'Atenciosamente,',
    );
    expect(b.map((e) => e.tipo).toList(), [
      TipoBloco.curto,
      TipoBloco.paragrafo,
      TipoBloco.item,
      TipoBloco.item,
      TipoBloco.curto,
    ]);
    expect(b[2].texto, 'Primeiro item');
  });
  test('vazio e CRLF', () {
    expect(separarBlocos('  '), isEmpty);
    expect(separarBlocos('a\r\n\r\nb').length, 2);
  });

  testWidgets('leitura justifica parágrafo e cabeçalho aparece', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FolhaDocumento(
              rotuloTipo: 'Ofício',
              numero: '2026/12/01-777',
              assunto: 'Reforma',
              texto:
                  'Senhor Secretário,\n\nVenho por meio deste solicitar providências urgentes quanto ao tema em questão, conforme exposto.',
            ),
          ),
        ),
      ),
    );
    expect(find.text('OFÍCIO Nº 2026/12/01-777'), findsOneWidget);
    expect(find.text('Assunto: Reforma'), findsOneWidget);
    final longo = t.widget<Text>(find.textContaining('Venho por meio'));
    expect(longo.textAlign, TextAlign.justify);
    final curto = t.widget<Text>(find.text('Senhor Secretário,'));
    expect(curto.textAlign, TextAlign.left);
  });

  testWidgets('edição justificada', (t) async {
    final c = TextEditingController(text: 'x');
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FolhaDocumento(
            rotuloTipo: 'Ofício',
            editor: EditorFolha(controller: c),
          ),
        ),
      ),
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).textAlign,
      TextAlign.justify,
    );
  });
}
