import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/domain/pedido_emenda_logica.dart';

PedidoEmendaForm _valido() => PedidoEmendaForm(
  demandaId: 7,
  emendaId: 1,
  beneficiarioNome: 'Associação X',
  objeto: 'Reforma da quadra',
  valor: 1500,
);

void main() {
  test('montarObjeto junta título e descrição e corta em palavra', () {
    expect(montarObjeto('Quadra', ''), 'Quadra');
    expect(montarObjeto('Quadra', 'Reforma'), 'Quadra — Reforma');
    final longo = montarObjeto('T', List.filled(200, 'palavra').join(' '));
    expect(longo.length, lessThan(420));
    expect(longo.endsWith('…'), isTrue);
  });

  test('preencherPedido usa munícipe, bairro e área da demanda', () {
    final f = preencherPedido(
      demandaId: 3,
      titulo: 'Ambulância',
      descricao: 'Precisa',
      area: 'Saúde',
      eleitorId: 9,
      municipeNome: ' Maria ',
      bairro: 'Centro',
    );
    expect(f.beneficiarioNome, 'Maria');
    expect(f.eleitorId, 9);
    expect(f.bairro, 'Centro');
    expect(f.area, 'saude');
    expect(f.objeto, 'Ambulância — Precisa');
    expect(f.origem, 'demanda');
  });

  test('moeda: máscara e valor', () {
    expect(formatarReais(1234.5), 'R\$ 1.234,50');
    expect(formatarCentavos(5), 'R\$ 0,05');
    expect(valorDeTexto('R\$ 1.234,56'), 1234.56);
    expect(valorDeTexto(''), isNull);
  });

  test('validarPedido aceita formulário completo', () {
    expect(validarPedido(_valido()), isEmpty);
  });

  test('validarPedido espelha o schema', () {
    final f = _valido()
      ..emendaId = null
      ..beneficiarioNome = 'A'
      ..objeto = 'ab'
      ..valor = 0;
    expect(
      validarPedido(f).keys,
      containsAll(['emendaId', 'beneficiarioNome', 'objeto', 'valor']),
    );
  });

  test('município exige IBGE de 7 dígitos', () {
    final f = _valido()..beneficiarioTipo = 'municipio';
    expect(validarPedido(f).containsKey('municipio'), isTrue);
    f.municipioIbge = '2927408';
    expect(validarPedido(f), isEmpty);
    f.municipioIbge = '123';
    expect(validarPedido(f).containsKey('municipio'), isTrue);
  });

  test('corpo omite nulos, formata data e inclui forcar', () {
    final f = _valido()..dataSolicitacao = DateTime(2026, 11, 7);
    final b = montarCorpoPedido(f, forcar: true);
    expect(b['dataSolicitacao'], '2026-11-07');
    expect(b['demandaId'], 7);
    expect(b['forcar'], true);
    expect(b.containsKey('bairro'), isFalse);
    expect(b.containsKey('municipioIbge'), isFalse);
  });
}
