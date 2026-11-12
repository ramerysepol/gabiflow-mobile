import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/services/push_filtro.dart';

void main() {
  group('decidirPush', () {
    test('exibe quando o tenant bate (ignora caixa)', () {
      expect(
        decidirPush(
          data: {'tenantId': 'Robson'},
          tenantAtual: 'robson',
          autenticado: true,
        ),
        DecisaoPush.exibir,
      );
    });
    test('ignora outro tenant', () {
      expect(
        decidirPush(
          data: {'tenantId': 'samuel'},
          tenantAtual: 'robson',
          autenticado: true,
        ),
        DecisaoPush.ignorarOutroTenant,
      );
    });
    test('ignora quando não autenticado', () {
      expect(
        decidirPush(
          data: {'tenantId': 'robson'},
          tenantAtual: 'robson',
          autenticado: false,
        ),
        DecisaoPush.ignorarNaoAutenticado,
      );
    });
    test('sem tenantId ou sem tenant atual exibe se autenticado', () {
      expect(
        decidirPush(data: {}, tenantAtual: 'robson', autenticado: true),
        DecisaoPush.exibir,
      );
      expect(
        decidirPush(
          data: {'tenantId': 'x'},
          tenantAtual: null,
          autenticado: true,
        ),
        DecisaoPush.exibir,
      );
    });
  });

  group('destinoDoPayload / rotaDoDestino', () {
    test('demanda com id', () {
      final d = destinoDoPayload({'tipo': 'demanda', 'demandaId': '7'});
      expect(d, 'd:7');
      expect(rotaDoDestino(d, rotaLista: '/l'), '/home/demands/7');
    });
    test('atrasadas agregado abre a Mesa filtrada', () {
      final d = destinoDoPayload({
        'tipo': 'demandas_atrasadas',
        'quantidade': '3',
      });
      expect(d, 'atrasadas');
      expect(rotaDoDestino(d, rotaLista: '/l'), '/home/demands?atrasadas=1');
    });
    test('atrasadas com demandaId abre o detalhe', () {
      expect(
        destinoDoPayload({'tipo': 'demandas_atrasadas', 'demandaId': '9'}),
        'd:9',
      );
    });
    test('whatsapp', () {
      final d = destinoDoPayload({
        'tipo': 'whatsapp_msg',
        'conversationId': '12',
      });
      expect(rotaDoDestino(d, rotaLista: '/l'), '/l/chat/12');
      expect(rotaDoDestino(null, rotaLista: '/l'), '/l');
    });
  });
}
