import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/financeiro/data/datasources/erro_financeiro.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/recusa_arquivo.dart';

void main() {
  test('mensagens por motivo', () {
    expect(
      mensagemRecusaArquivo('VALIDATION', {
        'campo': 'arquivo',
        'motivo': 'TIPO_NAO_PERMITIDO',
        'mime': 'application/zip',
      }),
      'Tipo de arquivo não aceito (application/zip)',
    );
    expect(
      mensagemRecusaArquivo('VALIDATION', {
        'campo': 'arquivo',
        'motivo': 'ARQUIVO_VAZIO',
      }),
      'Arquivo vazio',
    );
    expect(
      mensagemRecusaArquivo('TOO_LARGE', {
        'limiteBytes': 10485760,
      }, status: 413),
      'Arquivo acima de 10 MB',
    );
    expect(mensagemRecusaArquivo('TOO_LARGE', {}), 'Arquivo acima de 25 MB');
    expect(mensagemRecusaArquivo('VALIDATION', {'campo': 'valor'}), isNull);
  });

  test('ErroFinanceiro usa a mensagem específica', () {
    final e = ErroFinanceiro.deCorpo({
      'success': false,
      'error': 'Tipo de arquivo não permitido (x)',
      'code': 'VALIDATION',
      'details': {'campo': 'arquivo', 'motivo': 'TIPO_NAO_PERMITIDO'},
    }, 400);
    expect(e.mensagem, 'Tipo de arquivo não aceito');
  });
}
