import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/config_logica.dart';
import 'package:gabiflow_mobile/features/emendas/domain/status_logica.dart';

void main() {
  group('transicaoPermitida', () {
    test('avança e volta um passo por vez', () {
      expect(transicaoPermitida('solicitada', 'indicada').permitida, isTrue);
      expect(transicaoPermitida('solicitada', 'indicada').retrocesso, isFalse);
      final volta = transicaoPermitida('empenhada', 'indicada');
      expect(volta.permitida, isTrue);
      expect(volta.retrocesso, isTrue);
    });

    test('não pula etapas nem repete o status', () {
      expect(transicaoPermitida('solicitada', 'empenhada').permitida, isFalse);
      expect(transicaoPermitida('paga', 'paga').permitida, isFalse);
    });

    test('cancelar: permitido, exceto depois de executada', () {
      expect(transicaoPermitida('paga', 'cancelada').permitida, isTrue);
      expect(transicaoPermitida('executada', 'cancelada').permitida, isFalse);
      expect(
        transicaoPermitida('prestacao_contas', 'cancelada').permitida,
        isFalse,
      );
    });

    test('cancelada só reativa como solicitada (retrocesso)', () {
      final r = transicaoPermitida('cancelada', 'solicitada');
      expect(r.permitida, isTrue);
      expect(r.retrocesso, isTrue);
      expect(transicaoPermitida('cancelada', 'indicada').permitida, isFalse);
    });
  });

  group('statusAlcancaveis', () {
    test('primeiro status: próximo e cancelar', () {
      final o = statusAlcancaveis('solicitada');
      expect(o.map((e) => e.status), ['indicada', 'cancelada']);
    });

    test('meio do ciclo: próximo, anterior (retrocesso) e cancelar', () {
      final o = statusAlcancaveis('empenhada');
      expect(o.map((e) => e.status), ['liquidada', 'indicada', 'cancelada']);
      expect(o[1].retrocesso, isTrue);
    });

    test('final do ciclo não oferece cancelar nem próximo', () {
      expect(statusAlcancaveis('prestacao_contas').map((e) => e.status), [
        'executada',
      ]);
      expect(statusAlcancaveis('executada').map((e) => e.status), [
        'prestacao_contas',
        'paga',
      ]);
    });

    test('cancelada só volta para solicitada', () {
      expect(statusAlcancaveis('cancelada').single.status, 'solicitada');
    });
  });

  group('validarMudancaStatus', () {
    test('retrocesso exige comentário', () {
      expect(
        validarMudancaStatus(atual: 'paga', novo: 'liquidada'),
        contains('comentário'),
      );
      expect(
        validarMudancaStatus(
          atual: 'paga',
          novo: 'liquidada',
          comentario: 'Pagamento estornado',
        ),
        isNull,
      );
    });

    test('avisar sem destinatário é erro', () {
      expect(
        validarMudancaStatus(
          atual: 'solicitada',
          novo: 'indicada',
          avisar: true,
        ),
        contains('destinatário'),
      );
    });
  });

  group('montarCorpoStatus', () {
    test('avanço com valor, data e aviso', () {
      final c = montarCorpoStatus(
        atual: 'indicada',
        novo: 'empenhada',
        data: DateTime(2026, 11, 5),
        valor: 1500.5,
        avisar: true,
        mensagem: '  Olá  ',
        comentario: ' ok ',
      );
      expect(c['status'], 'empenhada');
      expect(c['data'], '2026-11-05');
      expect(c['valores'], {'empenhado': 1500.5});
      expect(c['avisarSolicitante'], true);
      expect(c['mensagem'], 'Olá');
      expect(c['comentario'], 'ok');
    });

    test('retrocesso e cancelamento não mandam data, valor nem aviso', () {
      final r = montarCorpoStatus(
        atual: 'paga',
        novo: 'liquidada',
        comentario: 'motivo',
        data: DateTime(2026, 1, 1),
        valor: 10,
        avisar: true,
      );
      expect(r.keys, unorderedEquals(['status', 'comentario']));
      final c = montarCorpoStatus(
        atual: 'indicada',
        novo: 'cancelada',
        data: DateTime(2026, 1, 1),
      );
      expect(c.keys, ['status']);
    });

    test('valor vai na chave certa de cada fase', () {
      expect(
        montarCorpoStatus(
          atual: 'empenhada',
          novo: 'liquidada',
          valor: 1,
        )['valores'],
        {'liquidado': 1.0},
      );
      expect(
        montarCorpoStatus(
          atual: 'liquidada',
          novo: 'paga',
          valor: 2,
        )['valores'],
        {'pago': 2.0},
      );
    });
  });

  test('vinculo TSE aponta para Dados do Parlamentar', () {
    expect(rotaDadosParlamentar, '/home/perfil/parlamentar');
    expect(permissaoDadosParlamentar, 'settings:parliamentarian');
  });
}
