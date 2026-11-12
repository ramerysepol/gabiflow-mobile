import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/arquivos/arquivo_remoto.dart';

void main() {
  test('nomeDoContentDisposition', () {
    expect(
      nomeDoContentDisposition('attachment; filename="rel.pdf"'),
      'rel.pdf',
    );
    expect(
      nomeDoContentDisposition('attachment; filename=dados.csv'),
      'dados.csv',
    );
    expect(
      nomeDoContentDisposition(
        "attachment; filename*=UTF-8''presta%C3%A7%C3%A3o.xlsx",
      ),
      'prestação.xlsx',
    );
    expect(nomeDoContentDisposition('inline'), isNull);
    expect(nomeDoContentDisposition(null), isNull);
  });
}
