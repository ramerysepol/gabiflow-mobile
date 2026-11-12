import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/domain/campos_opcionais.dart';

void main() {
  const originais = {
    'descricao': 'Pauta',
    'location': 'Gabinete',
    'url_evento': 'https://x.com',
    'notas_internas': null,
    'cor': '#3498db',
  };

  test('PUT: inalterado omite, alterado envia valor, esvaziado envia null', () {
    final corpo = corpoCamposOpcionais(
      edicao: true,
      originais: originais,
      atuais: {
        'descricao': 'Pauta', // inalterado
        'location': ' Plenário ', // alterado
        'url_evento': '  ', // esvaziado
        'notas_internas': '', // ja vazio
        'cor': null, // esvaziado
      },
    );
    expect(corpo.containsKey('descricao'), isFalse);
    expect(corpo['location'], 'Plenário');
    expect(corpo.containsKey('url_evento'), isTrue);
    expect(corpo['url_evento'], isNull);
    expect(corpo.containsKey('notas_internas'), isFalse);
    expect(corpo.containsKey('cor'), isTrue);
    expect(corpo['cor'], isNull);
  });

  test('PUT: campo antes vazio e agora preenchido envia valor', () {
    final corpo = corpoCamposOpcionais(
      edicao: true,
      originais: originais,
      atuais: {...originais, 'notas_internas': 'ligar antes'},
    );
    expect(corpo, {'notas_internas': 'ligar antes'});
  });

  test('POST: so envia preenchidos, nunca null', () {
    final corpo = corpoCamposOpcionais(
      edicao: false,
      atuais: {'descricao': 'x', 'location': '', 'cor': null},
    );
    expect(corpo, {'descricao': 'x'});
  });
}
