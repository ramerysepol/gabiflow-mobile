import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/rota_nova_demanda.dart';

void main() {
  test('com munícipe vinculado a conversa leva eleitorId', () {
    final u = Uri.parse(
      rotaNovaDemandaDaConversa(
        conversationId: 5,
        texto: 'Preciso de ajuda',
        constituentId: 42,
      ),
    );
    expect(u.path, '/home/demands/new');
    expect(u.queryParameters, {
      'conversationId': '5',
      'eleitorId': '42',
      'texto': 'Preciso de ajuda',
    });
  });

  test('sem munícipe não manda eleitorId', () {
    final u = Uri.parse(rotaNovaDemandaDaConversa(conversationId: 5));
    expect(u.queryParameters, {'conversationId': '5'});
  });
}
