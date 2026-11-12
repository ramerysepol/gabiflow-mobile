import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/nova_destinacao_logica.dart';

NovaDestinacaoForm _valido() => NovaDestinacaoForm()
  ..emendaId = 4
  ..beneficiarioNome = 'Associação X'
  ..objeto = 'Reforma da quadra'
  ..valor = 1500;

void main() {
  group('validarPasso', () {
    test('passo 1 exige emenda', () {
      expect(validarPasso(1, NovaDestinacaoForm()), contains('emendaId'));
      expect(validarPasso(1, _valido()), isEmpty);
    });

    test('passo 2: município exige IBGE de 7 dígitos', () {
      final f = _valido()..beneficiarioTipo = 'municipio';
      expect(validarPasso(2, f), contains('municipio'));
      f.municipioIbge = '2927408';
      expect(validarPasso(2, f), isEmpty);
    });

    test('passo 2: nome do beneficiário obrigatório', () {
      final f = _valido()..beneficiarioNome = ' ';
      expect(validarPasso(2, f), contains('beneficiarioNome'));
    });

    test('passo 3: objeto e valor', () {
      final f = _valido()
        ..objeto = 'ab'
        ..valor = 0;
      expect(validarPasso(3, f).keys, containsAll(['objeto', 'valor']));
      expect(validarPasso(3, _valido()), isEmpty);
    });

    test('primeiroPassoInvalido aponta o passo certo', () {
      expect(primeiroPassoInvalido(_valido()), isNull);
      expect(primeiroPassoInvalido(_valido()..emendaId = null), 1);
      expect(primeiroPassoInvalido(_valido()..objeto = ''), 3);
    });
  });

  test('excedeSaldo respeita a tolerância de meio centavo', () {
    expect(excedeSaldo(100, 100), isFalse);
    expect(excedeSaldo(100.004, 100), isFalse);
    expect(excedeSaldo(100.01, 100), isTrue);
    expect(excedeSaldo(null, 100), isFalse);
    expect(excedeSaldo(100, null), isFalse);
  });

  group('montarCorpoNova', () {
    test('só leva chaves preenchidas e a data em ISO', () {
      final f = _valido()..dataSolicitacao = DateTime(2026, 3, 9);
      final c = montarCorpoNova(f);
      expect(c['beneficiarioNome'], 'Associação X');
      expect(c['valor'], 1500);
      expect(c['dataSolicitacao'], '2026-03-09');
      expect(c.containsKey('bairro'), isFalse);
      expect(c.containsKey('forcar'), isFalse);
      expect(c.containsKey('demandaId'), isFalse);
    });

    test('forcar e origem demanda quando há demanda vinculada', () {
      final f = _valido()..demandaId = 9;
      final c = montarCorpoNova(f, forcar: true);
      expect(c['forcar'], true);
      expect(c['origem'], 'demanda');
      expect(c['demandaId'], 9);
    });

    test('CNPJ só para entidade', () {
      final f = _valido()..cnpj = '12.345.678/0001-90';
      expect(montarCorpoNova(f)['beneficiarioCnpj'], '12.345.678/0001-90');
      f.beneficiarioTipo = 'orgao';
      expect(montarCorpoNova(f).containsKey('beneficiarioCnpj'), isFalse);
    });
  });

  test('formatarCnpj aplica a máscara e limita a 14 dígitos', () {
    expect(formatarCnpj('12345678000190'), '12.345.678/0001-90');
    expect(formatarCnpj('1234'), '12.34');
    expect(formatarCnpj('123456780001901234'), '12.345.678/0001-90');
  });

  test('nomeEhAutomatico', () {
    expect(nomeEhAutomatico(''), isTrue);
    expect(nomeEhAutomatico('Prefeitura Municipal de X'), isTrue);
    expect(nomeEhAutomatico('Associação Y'), isFalse);
  });
}
