import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/documentos/data/documento_modelos.dart';

void main() {
  test(
    'eleitor_id nulo ou ausente não vira munícipe; 1 é um munícipe verdadeiro',
    () {
      final base = {'id': 1, 'titulo': 'Of', 'conteudo': 'x'};
      expect(
        DocumentoLinha.fromJson({...base, 'eleitor_id': null}).eleitorId,
        isNull,
      );
      expect(
        DocumentoDetalhe.fromJson({...base, 'eleitor_id': null}).eleitorId,
        isNull,
      );
      expect(DocumentoDetalhe.fromJson(base).eleitorId, isNull);
      expect(
        DocumentoDetalhe.fromJson({...base, 'eleitor_id': 1}).eleitorId,
        1,
      );
    },
  );
}
