import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/auth/modulos.dart';
import 'package:gabiflow_mobile/features/auth/data/models/user_model.dart';

void main() {
  group('moduloHabilitado', () {
    test('ausente ou vazio = tudo habilitado', () {
      expect(moduloHabilitado(null, Modulos.emendas), isTrue);
      expect(moduloHabilitado(const {}, Modulos.emendas), isTrue);
    });
    test('chave inexistente = habilitado', () {
      expect(
        moduloHabilitado(const {'events': false}, Modulos.emendas),
        isTrue,
      );
    });
    test('so false desliga', () {
      expect(
        moduloHabilitado(const {'emendas': false}, Modulos.emendas),
        isFalse,
      );
      expect(
        moduloHabilitado(const {'emendas': true}, Modulos.emendas),
        isTrue,
      );
    });
  });

  group('UserModel.features', () {
    Map<String, dynamic> base() => {
      'id': 1,
      'name': 'A',
      'email': 'a@a',
      'role': 'admin',
    };
    test('le o objeto', () {
      final u = UserModel.fromJson({
        ...base(),
        'features': {'financeiro': false},
      });
      expect(u.features, {'financeiro': false});
      expect(UserModel.fromJson(u.toJson()).features, {'financeiro': false});
    });
    test('ausente ou invalido vira null', () {
      expect(UserModel.fromJson(base()).features, isNull);
      expect(
        UserModel.fromJson({...base(), 'features': <dynamic>[]}).features,
        isNull,
      );
    });
  });
}
