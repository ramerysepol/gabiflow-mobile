import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/data/models/numero_whatsapp.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/contato_textos.dart';

void main() {
  test('demandas no singular e plural', () {
    expect(textoDemandasRegistradas(0), '0 demandas registradas');
    expect(textoDemandasRegistradas(1), '1 demanda registrada');
    expect(textoDemandasRegistradas(3), '3 demandas registradas');
  });

  test('wa.me so com digitos', () {
    expect(telefoneParaWaMe('+55 (71) 99999-0000'), '5571999990000');
    expect(telefoneParaWaMe('abc'), '');
  });

  test('textos de opt-out iguais aos da web', () {
    expect(
      confirmacaoOptOut(bloqueadoAtualmente: true),
      'Desbloquear este contato? Ele voltará a receber mensagens por WhatsApp.',
    );
    expect(
      confirmacaoOptOut(bloqueadoAtualmente: false),
      'Bloquear este contato? Ele deixará de receber templates, campanhas e mensagens automáticas.',
    );
    expect(descricaoOptOut(bloqueado: false), 'Recebe mensagens por WhatsApp');
    expect(
      descricaoOptOut(
        bloqueado: true,
        desde: '01/11/2026',
        template: 'consentimento',
      ),
      'Pediu para não receber mensagens em 01/11/2026 (template consentimento)',
    );
    expect(
      descricaoOptOut(bloqueado: true),
      'Pediu para não receber mensagens',
    );
  });

  test('bairro e cidade', () {
    expect(bairroCidade('Pituba', 'Salvador'), 'Pituba, Salvador');
    expect(bairroCidade('Pituba', null), 'Pituba');
    expect(bairroCidade(null, 'Salvador'), '');
  });

  test('numero padrao: marcado, senao o primeiro, senao nulo', () {
    NumeroWhatsapp n(String id, {bool p = false}) => NumeroWhatsapp(
      phoneNumberId: id,
      rotulo: id,
      telefone: '',
      provedor: '',
      padrao: p,
    );
    expect(
      NumeroWhatsapp.escolherPadrao([n('a'), n('b', p: true)])!.phoneNumberId,
      'b',
    );
    expect(NumeroWhatsapp.escolherPadrao([n('a'), n('b')])!.phoneNumberId, 'a');
    expect(NumeroWhatsapp.escolherPadrao([]), isNull);
  });
}
