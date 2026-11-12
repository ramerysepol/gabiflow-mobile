import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/nova_conversa_logica.dart';

void main() {
  test('sem mensagem inicial nao ha aviso', () {
    expect(avisoMensagemInicial({'id': 1}, pediuMensagem: false), isNull);
  });
  test('enviada true: sem aviso', () {
    expect(
      avisoMensagemInicial({
        'mensagemInicial': {'enviada': true, 'messageId': 'x'},
      }, pediuMensagem: true),
      isNull,
    );
  });
  test('janela fechada orienta usar modelo aprovado', () {
    final a = avisoMensagemInicial({
      'mensagemInicial': {
        'enviada': false,
        'motivo': 'JANELA_FECHADA',
        'mensagem': 'Fora da janela de 24h.',
      },
    }, pediuMensagem: true);
    expect(a, contains('modelo aprovado'));
    expect(a, contains('Conversa criada'));
  });
  test('outros motivos mostram a mensagem do servidor', () {
    final a = avisoMensagemInicial({
      'mensagemInicial': {
        'enviada': false,
        'motivo': 'OPT_OUT',
        'mensagem': 'Contato pediu para sair.',
      },
    }, pediuMensagem: true);
    expect(a, contains('Contato pediu para sair'));
  });
  test('servidor antigo: nao afirma que enviou', () {
    final a = avisoMensagemInicial({'id': 1}, pediuMensagem: true);
    expect(a, contains('não foi possível confirmar'));
  });
  test('erro cru sem "Exception: " (item 15)', () {
    expect(
      textoErroNovaConversa(Exception('Telefone invalido')),
      'Telefone invalido',
    );
  });
}
