import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/arquivos/arquivo_remoto.dart';
import 'package:gabiflow_mobile/features/financeiro/data/datasources/erro_financeiro.dart';
import 'package:gabiflow_mobile/features/financeiro/data/datasources/lancamentos_datasource.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/lancamento_models.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/acoes_lancamento.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/estorno_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/nota_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/operacao_longa.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/reducao_foto.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/tipos_anexo.dart';
import 'package:gabiflow_mobile/features/financeiro/presentation/providers/financeiro_providers.dart';
import 'package:image/image.dart' as img;

DioException _http(int status, Object? corpo) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
    data: corpo,
  ),
);

String _moeda(double v) => 'R\$ ${v.toStringAsFixed(2)}';

void main() {
  group('permissão dos botões (itens 2 e 9)', () {
    test('Estornar exige finances:create, não edit', () {
      expect(mostrarEstornar(temCriar: true, tipo: 'despesa'), isTrue);
      expect(mostrarEstornar(temCriar: false, tipo: 'despesa'), isFalse);
    });

    test('estorno não mostra Editar nem Estornar', () {
      expect(mostrarEditar(temEditar: true, tipo: 'estorno'), isFalse);
      expect(mostrarEstornar(temCriar: true, tipo: 'estorno'), isFalse);
      expect(mostrarEditar(temEditar: true, tipo: 'despesa'), isTrue);
      expect(mostrarEditar(temEditar: false, tipo: 'despesa'), isFalse);
    });
  });

  group('estorno parcial (item 3)', () {
    test('o teto é o restante informado pelo servidor', () {
      expect(tetoEstorno(valorTotal: 100, valorRestante: 40), 40);
      expect(tetoEstorno(valorTotal: 100, valorRestante: 0), 0);
      expect(tetoEstorno(valorTotal: 100, valorRestante: 250), 100);
    });

    test('sem valorRestante (servidor antigo) vale o valor total', () {
      expect(tetoEstorno(valorTotal: 100), 100);
    });

    test('valor acima do restante é recusado com o limite correto', () {
      expect(validarValorEstorno(60, 40, _moeda), contains('40.00'));
      expect(validarValorEstorno(40, 40, _moeda), isNull);
      expect(validarValorEstorno(0, 40, _moeda), isNotNull);
      expect(validarValorEstorno(10, 0, _moeda), contains('já foi estornado'));
    });

    test('valor igual ao teto vai como nulo (estorno do restante)', () {
      expect(valorEnviadoEstorno(40, 40), isNull);
      expect(valorEnviadoEstorno(15, 40), 15);
    });

    test(
      'o detalhe lê valorEstornado e valorRestante, ausentes viram nulo',
      () {
        final base = {
          'id': 1,
          'tipo': 'despesa',
          'status': 'pago',
          'valor': 100,
          'descricao': 'x',
        };
        final com = LancamentoDetalhe.fromJson({
          ...base,
          'valorEstornado': 60,
          'valorRestante': 40.5,
        });
        expect(com.valorEstornado, 60);
        expect(com.valorRestante, 40.5);
        final sem = LancamentoDetalhe.fromJson(base);
        expect(sem.valorEstornado, isNull);
        expect(sem.valorRestante, isNull);
      },
    );

    test('o 400 do servidor chega com a mensagem dele', () {
      final e = ErroFinanceiro.de(
        _http(400, {
          'success': false,
          'error': 'Valor do estorno deve ser entre R\$ 0,01 e R\$ 40,00',
        }),
      );
      expect(e.mensagem, contains('R\$ 40,00'));
    });
  });

  group('anexos aceitos pelo servidor (item 4)', () {
    test('xml, csv e octet-stream não são oferecidos nem aceitos', () {
      expect(mimeAnexoDe('nfe.xml'), isNull);
      expect(mimeAnexoDe('planilha.csv'), isNull);
      expect(extensoesAnexo, isNot(contains('xml')));
      expect(validarAnexo('nfe.xml', 100), isNotNull);
    });

    test(
      'mimeDe do datasource usa o MIME aceito (ppt, txt) e não octet-stream',
      () {
        expect(mimeDe('a.ppt').toString(), contains('powerpoint'));
        expect(mimeDe('a.txt').toString(), contains('text/plain'));
        expect(mimeDe('a.xml').toString(), contains('octet-stream'));
      },
    );
  });

  group('leitura da nota por IA (item 10)', () {
    test('mensagem clara para cada código de erro', () {
      expect(
        mensagemLeituraNota(
          _http(413, {
            'success': false,
            'error': 'x',
            'code': 'ARQUIVO_GRANDE',
          }),
        ),
        contains('10 MB'),
      );
      expect(
        mensagemLeituraNota(
          _http(503, {
            'success': false,
            'error': 'x',
            'code': 'IA_NAO_CONFIGURADA',
          }),
        ),
        contains('não está configurada'),
      );
      expect(
        mensagemLeituraNota(
          _http(502, {'success': false, 'error': 'x', 'code': 'IA_FALHOU'}),
        ),
        contains('não conseguiu ler'),
      );
    });

    test('502 em HTML (proxy) vira "demorou demais"', () {
      expect(
        mensagemLeituraNota(_http(502, '<html></html>')),
        contains('demorou'),
      );
    });

    test('quais arquivos a IA lê', () {
      expect(notaLegivelPelaIa('nota.jpg'), isTrue);
      expect(notaLegivelPelaIa('nota.PNG'), isTrue);
      expect(notaLegivelPelaIa('nota.webp'), isTrue);
      expect(notaLegivelPelaIa('nota.txt'), isTrue);
      expect(notaLegivelPelaIa('nota.pdf'), isFalse);
      expect(notaLegivelPelaIa('nota.heic'), isFalse);
      expect(ehFotoDeNota('nota.txt'), isFalse);
      expect(ehFotoDeNota('nota.jpeg'), isTrue);
    });
  });

  group('operação longa (item 11)', () {
    test(
      '502/504/524 em HTML e timeout de recebimento = servidor continua',
      () {
        for (final s in [502, 504, 524]) {
          expect(
            servidorContinuaTrabalhando(_http(s, '<html></html>')),
            isTrue,
          );
        }
        expect(
          servidorContinuaTrabalhando(
            DioException(
              requestOptions: RequestOptions(path: '/x'),
              type: DioExceptionType.receiveTimeout,
            ),
          ),
          isTrue,
        );
      },
    );

    test('erro de negócio, 400 e 500 não contam', () {
      expect(
        servidorContinuaTrabalhando(
          _http(502, {'success': false, 'error': 'x'}),
        ),
        isFalse,
      );
      expect(
        servidorContinuaTrabalhando(_http(400, {'success': false})),
        isFalse,
      );
      expect(servidorContinuaTrabalhando(const ErroFinanceiro('x')), isFalse);
    });

    test(
      'download do PDF: a mensagem amigável do ArquivoRemoto também conta',
      () {
        expect(
          downloadPodeEstarEmAndamento(
            const ArquivoRemotoException(
              'Não foi possível baixar o arquivo: O servidor está indisponível no momento.',
            ),
          ),
          isTrue,
        );
        expect(
          downloadPodeEstarEmAndamento(
            const ArquivoRemotoException('Prestação sem PDF'),
          ),
          isFalse,
        );
      },
    );
  });

  group('foto reduzida antes do envio (item 12)', () {
    test('lado maior vai a 2000 px em JPEG', () {
      final grande = img.Image(width: 4000, height: 3000);
      final bytes = Uint8List.fromList(img.encodePng(grande));
      final saida = img.decodeImage(reduzirFotoParaEnvio(bytes))!;
      expect(saida.width, ladoMaximoFoto);
      expect(saida.height, 1500);
      // Retrato: a altura é o lado maior.
      final retrato = Uint8List.fromList(
        img.encodePng(img.Image(width: 3000, height: 4000)),
      );
      final r = img.decodeImage(reduzirFotoParaEnvio(retrato))!;
      expect(r.height, ladoMaximoFoto);
    });

    test('foto pequena não é ampliada e arquivo que não é imagem falha', () {
      final pequena = Uint8List.fromList(
        img.encodePng(img.Image(width: 800, height: 600)),
      );
      expect(img.decodeImage(reduzirFotoParaEnvio(pequena))!.width, 800);
      expect(
        () => reduzirFotoParaEnvio(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(ehImagemReduzivel('a.jpg'), isTrue);
      expect(ehImagemReduzivel('a.pdf'), isFalse);
    });
  });

  test(
    'gravar atualiza saldo, listas, detalhes, prestações e orçamento (item 5)',
    () async {
      var saldo = 0, lista = 0, detalhe = 0;
      final c = ProviderContainer(
        overrides: [
          saldoProvider.overrideWith((ref, comp) async {
            saldo++;
            throw StateError('x');
          }),
          lancamentosListaProvider.overrideWith((ref, f) async {
            lista++;
            throw StateError('x');
          }),
          lancamentoProvider.overrideWith((ref, id) async {
            detalhe++;
            throw StateError('x');
          }),
        ],
      );
      addTearDown(c.dispose);
      c.listen(saldoProvider('2026-11'), (_, __) {});
      c.listen(lancamentoProvider(7), (_, __) {});
      await Future<void>.delayed(Duration.zero);
      expect([saldo, detalhe], [1, 1]);

      // Qualquer lançamento aberto recarrega, não só o informado.
      financeiroAtualizadoNoContainer(c);
      await Future<void>.delayed(Duration.zero);
      expect([saldo, detalhe], [2, 2]);
      expect(lista, 0);
    },
  );
}
