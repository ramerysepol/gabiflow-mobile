import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/data/datasources/legislativo_http.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/sessao_model.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/paginacao_alertas.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/recarregar_apos_espera.dart';

DioException _dio(DioExceptionType t, {int? status}) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: t,
    response: status == null
        ? null
        : Response(requestOptions: req, statusCode: status, data: '<html/>'),
  );
}

void main() {
  group('servidorContinuaTrabalhando', () {
    test('timeout de recebimento e 502/504/524', () {
      expect(
        servidorContinuaTrabalhando(_dio(DioExceptionType.receiveTimeout)),
        isTrue,
      );
      for (final s in [502, 504, 524]) {
        expect(
          servidorContinuaTrabalhando(
            _dio(DioExceptionType.badResponse, status: s),
          ),
          isTrue,
        );
      }
    });
    test('500, 503, conexão e erro de negócio não', () {
      expect(
        servidorContinuaTrabalhando(
          _dio(DioExceptionType.badResponse, status: 500),
        ),
        isFalse,
      );
      expect(
        servidorContinuaTrabalhando(_dio(DioExceptionType.connectionError)),
        isFalse,
      );
      expect(
        servidorContinuaTrabalhando(const ErroLegislativo('x', status: 409)),
        isFalse,
      );
    });
  });

  group('briefing preso', () {
    final agora = DateTime(2026, 11, 11, 12);
    Briefing b(String status, DateTime? criado) =>
        Briefing(status: status, criadoEm: criado);
    test('gerando há menos de 10 min está em andamento', () {
      final x = b('gerando', agora.subtract(const Duration(minutes: 3)));
      expect(x.presoEm(agora), isFalse);
      expect(x.emAndamentoEm(agora), isTrue);
    });
    test('gerando há 10 min ou mais está preso e libera o botão', () {
      final x = b('gerando', agora.subtract(const Duration(minutes: 10)));
      expect(x.presoEm(agora), isTrue);
      expect(x.emAndamentoEm(agora), isFalse);
    });
    test('pronto nunca é preso', () {
      expect(
        b('pronto', agora.subtract(const Duration(hours: 2))).presoEm(agora),
        isFalse,
      );
    });
  });

  group('paginação de alertas após marcar como lido', () {
    test('sem remoções avança; com remoções repete a página', () {
      expect(paginaParaCarregarMais(2, 0), 3);
      expect(paginaParaCarregarMais(2, 1), 2);
    });
    test('mesclagem descarta repetidos e mantém os recuperados', () {
      expect(mesclarPorId<int>([1, 2, 3], [3, 4], (e) => e), [1, 2, 3, 4]);
    });
  });

  test('recarregarComTentativas repete e para quando inativo', () async {
    var chamadas = 0;
    var ativo = true;
    await recarregarComTentativas(
      () async {
        chamadas++;
        if (chamadas == 2) ativo = false;
      },
      ativo: () => ativo,
      aguardar: (_) async {},
    );
    expect(chamadas, 2);
  });
}
