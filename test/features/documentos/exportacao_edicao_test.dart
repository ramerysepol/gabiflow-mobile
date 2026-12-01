import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/documentos/domain/documento_corpos.dart';
import 'package:gabiflow_mobile/features/documentos/domain/exportacao_docx.dart';

void main() {
  test('docx indisponível no servidor antigo vira mensagem clara', () {
    expect(
      mensagemExportacaoDocx(
        'Exportação em .docx ainda não está disponível. Use o formato txt ou o PDF.',
      ),
      mensagemDocxIndisponivel,
    );
    expect(
      mensagemExportacaoDocx('Documento não encontrado.'),
      'Documento não encontrado.',
    );
  });

  test('editar sem mudança não envia nada', () {
    expect(
      corpoEditar(
        titulo: ' A ',
        conteudo: 'B',
        tituloOriginal: 'A',
        conteudoOriginal: 'B',
      ),
      isEmpty,
    );
  });

  test('só o título mudou: não reenvia o conteudo', () {
    expect(
      corpoEditar(
        titulo: 'Novo',
        conteudo: 'B',
        tituloOriginal: 'A',
        conteudoOriginal: 'B',
      ),
      {'titulo': 'Novo'},
    );
  });

  test('texto mudou: manda só o conteudo em texto puro', () {
    final m = corpoEditar(
      titulo: 'A',
      conteudo: 'C',
      tituloOriginal: 'A',
      conteudoOriginal: 'B',
    );
    expect(m, {'conteudo': 'C'});
  });
}
