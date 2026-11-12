import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/canais_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/conexao_qr_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/numeros_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/painel_web.dart';

void main() {
  group('QR Z-API', () {
    test('conectado', () {
      final e = interpretarConnect({'connected': true, 'phoneNumber': '5571'});
      expect(e.fase, FaseQr.conectado);
      expect(e.telefone, '5571');
    });
    test('aguardando leitura com qr', () {
      final e = interpretarConnect({
        'connected': false,
        'qrcode': 'data:image/png;base64,AAAA',
      });
      expect(e.fase, FaseQr.aguardandoLeitura);
      expect(e.mostraQr, isTrue);
    });
    test('sem qr vira erro', () {
      expect(interpretarConnect({'connected': false}).fase, FaseQr.erro);
    });
    test('status mantem QR enquanto nao conectou', () {
      const atual = EstadoQr(FaseQr.aguardandoLeitura, qrcode: 'x');
      expect(
        interpretarStatus({'configured': true, 'connected': false}, atual),
        same(atual),
      );
      expect(
        interpretarStatus({
          'configured': true,
          'connected': true,
        }, atual).conectado,
        isTrue,
      );
      expect(
        interpretarStatus({'configured': false}, atual).fase,
        FaseQr.semCredenciais,
      );
    });
    test('renovacao do QR', () {
      final t = DateTime(2026, 1, 1, 10);
      expect(qrPrecisaRenovar(t, t.add(const Duration(seconds: 10))), isFalse);
      expect(qrPrecisaRenovar(t, t.add(const Duration(seconds: 18))), isTrue);
    });
    test('decodifica data URI, base64 puro e url', () {
      final b64 = base64Encode([1, 2, 3]);
      expect(decodificarQr('data:image/png;base64,$b64').bytes, [1, 2, 3]);
      expect(decodificarQr(b64).bytes, [1, 2, 3]);
      expect(decodificarQr('https://x/y.png').url, 'https://x/y.png');
      expect(decodificarQr('@@@').bytes, isNull);
    });
  });

  group('numeros', () {
    test('lista de credentials/list', () {
      final l = numerosDeResposta({
        'channels': {
          'whatsapp': [
            {
              'id': 1,
              'servico': 'zapi',
              'isDefault': true,
              'phoneNumber': '5571999998888',
              'connectionStatus': 'connected',
              'smartphoneConnected': false,
            },
            {'id': 2, 'servico': 'meta_oficial'},
          ],
        },
      });
      expect(l.length, 2);
      expect(l.first.padrao, isTrue);
      expect(rotuloConexao(l.first), 'Conectado (celular offline)');
      expect(l.last.provedor, 'Meta oficial');
    });
    test('validacoes Meta', () {
      expect(validarPin('123'), isNotNull);
      expect(validarPin('123456'), isNull);
      expect(validarNomeExibicao('ab'), isNotNull);
      expect(validarNomeExibicao('Gabinete'), isNull);
      expect(validarCodigo('12'), isNotNull);
    });
  });

  group('canais e painel web', () {
    test('estado dos canais', () {
      final env = {
        'channels': {
          'instagram': {'connected': true, 'accountName': 'gab'},
          'messenger': {'connected': false},
        },
      };
      final ig = canalDeResposta(env, CanalSocial.instagram);
      expect(ig.conectado, isTrue);
      expect(ig.nomeConta, 'gab');
      expect(canalDeResposta(env, CanalSocial.messenger).conectado, isFalse);
      expect(canalDeResposta({}, CanalSocial.instagram).conectado, isFalse);
    });
    test('codigo do widget escapa o titulo', () {
      final c = codigoWidgetSite(
        subdominio: 'robson',
        cor: '#16A34A',
        titulo: 'A"<b>',
      );
      expect(
        c,
        contains('https://robson.gabiflow.com.br/widget/gabiflow-chat.js'),
      );
      expect(c, contains('data-title="A&quot;&lt;b&gt;"'));
      expect(corValida('#16A34A'), isTrue);
      expect(corValida('16A34A'), isFalse);
    });
    test('url do painel', () {
      expect(
        montarUrlPainel('robson', caminhoCanais).toString(),
        'https://robson.gabiflow.com.br/dashboard/settings/channels',
      );
      expect(montarUrlPainel('', caminhoCanais), isNull);
      expect(montarUrlPainel(null, caminhoCanais), isNull);
    });
  });
}
