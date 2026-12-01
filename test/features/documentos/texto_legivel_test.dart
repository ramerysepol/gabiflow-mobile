import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/documentos/domain/texto_legivel.dart';

void main() {
  test('texto puro passa intacto', () {
    expect(
      textoLegivel('Senhor Secretário,\n\nSolicito.'),
      'Senhor Secretário,\n\nSolicito.',
    );
  });

  test('HTML vira parágrafos sem tags', () {
    expect(
      textoLegivel('<p>Primeiro &amp; único</p><p>Segundo<br>linha</p>'),
      'Primeiro & único\n\nSegundo\nlinha',
    );
  });

  test('cerca de código e tags escapadas não aparecem', () {
    expect(
      textoLegivel(
        '```html\n&lt;p&gt;Olá&lt;/p&gt;\n&lt;p&gt;Mundo&lt;/p&gt;\n```',
      ),
      'Olá\n\nMundo',
    );
  });

  test('lista vira itens com hífen e style/comentário somem', () {
    expect(
      textoLegivel('<style>p{}</style><!-- x --><ul><li>A</li><li>B</li></ul>'),
      '- A\n- B',
    );
  });

  test('sinal de menor em texto comum é preservado', () {
    expect(textoLegivel('idade < 5 anos e > 2'), 'idade < 5 anos e > 2');
  });

  test('nulo e vazio', () {
    expect(textoLegivel(null), '');
    expect(textoLegivel('  \n '), '');
  });
}
