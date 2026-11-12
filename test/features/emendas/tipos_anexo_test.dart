import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/tipos_anexo.dart';

void main() {
  test('tipos que o servidor aceita recebem o MIME certo', () {
    expect(mimeAnexoDe('foto.JPG'), 'image/jpeg');
    expect(mimeAnexoDe('doc.pdf'), 'application/pdf');
    expect(mimeAnexoDe('planilha.xlsx'), contains('spreadsheetml'));
    expect(mimeAnexoDe('apresentacao.ppt'), 'application/vnd.ms-powerpoint');
    expect(mimeAnexoDe('apresentacao.pptx'), contains('presentationml'));
    expect(mimeAnexoDe('nota.txt'), 'text/plain');
  });

  test('csv, xml e desconhecidos não são aceitos (o servidor os recusa)', () {
    expect(mimeAnexoDe('dados.csv'), isNull);
    expect(mimeAnexoDe('nota.xml'), isNull);
    expect(mimeAnexoDe('arquivo'), isNull);
    expect(extensoesAnexo, isNot(contains('csv')));
    expect(extensoesAnexo, contains('pptx'));
  });

  test('limite é 25 MB, não 10', () {
    expect(limiteAnexoBytes, 25 * 1024 * 1024);
    expect(validarAnexo('a.pdf', 11 * 1024 * 1024), isNull);
    expect(validarAnexo('a.pdf', 26 * 1024 * 1024), contains('25 MB'));
    expect(validarAnexo('a.csv', 10), contains('não aceito'));
  });
}
