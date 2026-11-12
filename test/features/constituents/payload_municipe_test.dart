import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_model.dart';
import 'package:gabiflow_mobile/features/constituents/domain/municipe_form_valores.dart';
import 'package:gabiflow_mobile/features/constituents/domain/payload_municipe.dart';

ConstituentModel _ficha({
  String? nivel = 'high',
  String? genero = 'Masculino',
  String? estado = 'BA',
  String? educacao = 'medio_completo',
}) => ConstituentModel.fromJson({
  'id': '10',
  'nome': 'Maria Souza',
  'cpf': '12345678909',
  'email': 'maria@x.com',
  'telefone': '(71) 99999-0000',
  'cidade': 'Salvador',
  'estado': estado,
  'cep': '40000-000',
  'bairro': 'Pituba',
  'genero': genero,
  'educacao': educacao,
  'nivel_apoio': nivel,
  'voluntario': true,
  'tags': ['a', 'b'],
  'interesses': ['saúde'],
  'redes_sociais': {'instagram': 'maria', 'tiktok': 'mm'},
  'renda': '1500.5',
  'origem': 'Evento',
  'data_nascimento': '1990-05-10T00:00:00.000Z',
  'ultimo_contato': '2026-10-01T12:00:00.000Z',
  'observacoes': 'nota',
  'representante': {
    'id': 7,
    'nome': 'Líder',
    'organizacao': null,
    'cargo': null,
  },
});

void main() {
  group('edição sem tocar nos campos', () {
    // Valores que a web grava e o formulário antigo apagava.
    for (final nivel in [
      'high',
      'medium',
      'low',
      'undecided',
      'opposed',
      'neutro',
      'alto',
      'medio',
      'baixo',
    ]) {
      test('nível "$nivel" não vai no payload', () {
        final ini = MunicipeFormValores.deModelo(_ficha(nivel: nivel));
        expect(montarPayloadEdicao(ini, ini), isEmpty);
        expect(ini.nivelApoio, nivel); // valor preservado, nunca normalizado
      });
    }

    test(
      'gênero/estado/escolaridade fora da lista não são enviados vazios',
      () {
        final m = _ficha(
          genero: 'Não binário',
          estado: 'Bahia',
          educacao: 'tecnico',
        );
        final ini = MunicipeFormValores.deModelo(m);
        expect(montarPayloadEdicao(ini, ini), isEmpty);
        expect(ini.educacao, 'tecnico');
      },
    );

    test('gênero misturado do banco é só exibição', () {
      for (final g in ['male', 'Male', 'M', 'masculino', 'Masculino']) {
        final ini = MunicipeFormValores.deModelo(_ficha(genero: g));
        expect(ini.genero, 'male');
        expect(montarPayloadEdicao(ini, ini), isEmpty);
      }
    });

    test('redes desconhecidas, interesses, renda e datas permanecem', () {
      final ini = MunicipeFormValores.deModelo(_ficha());
      expect(ini.renda, '1500,50');
      expect(ini.dataNascimento, '1990-05-10');
      expect(ini.ultimoContato, '2026-10-01');
      expect(ini.telefone, '71999990000');
      expect(ini.representanteId, 7);
      expect(montarPayloadEdicao(ini, ini), isEmpty);
    });
  });

  group('edição com mudanças', () {
    test('só o campo alterado vai, os demais ficam de fora', () {
      final ini = MunicipeFormValores.deModelo(_ficha());
      final p = montarPayloadEdicao(ini, ini.copyWith(bairro: 'Barra'));
      expect(p, {'bairro': 'Barra'});
    });

    test('trocar o nível de apoio envia o vocabulário da web', () {
      final ini = MunicipeFormValores.deModelo(_ficha(nivel: 'neutro'));
      final p = montarPayloadEdicao(ini, ini.copyWith(nivelApoio: 'opposed'));
      expect(p, {'nivel_apoio': 'opposed'});
    });

    test('limpar um campo de propósito envia vazio/nulo', () {
      final ini = MunicipeFormValores.deModelo(_ficha());
      final p = montarPayloadEdicao(
        ini,
        ini.copyWith(
          email: '',
          renda: '',
          ultimoContato: '',
          representanteId: null,
        ),
      );
      expect(p['email'], '');
      expect(p['renda'], isNull);
      expect(p.containsKey('renda'), isTrue);
      expect(p['ultimo_contato'], isNull);
      expect(p['representante_id'], isNull);
      expect(p.containsKey('representante_id'), isTrue);
    });

    test('renda equivalente escrita de outro jeito não conta como mudança', () {
      final ini = MunicipeFormValores.deModelo(_ficha());
      expect(montarPayloadEdicao(ini, ini.copyWith(renda: '1.500,5')), isEmpty);
    });

    test(
      'renda com separador de milhar vai como número (edição e criação)',
      () {
        final ini = MunicipeFormValores.deModelo(_ficha());
        final p = montarPayloadEdicao(ini, ini.copyWith(renda: '2.500,75'));
        expect(p['renda'], 2500.75);
        final c = montarPayloadCriacao(ini.copyWith(renda: '1.500,50'));
        expect(c['renda'], 1500.5);
        expect(c['renda'], isA<double>());
      },
    );

    test('listas e redes sociais mudadas vão completas', () {
      final ini = MunicipeFormValores.deModelo(_ficha());
      final p = montarPayloadEdicao(
        ini,
        ini.copyWith(
          tags: ['a'],
          redesSociais: {'instagram': 'novo', 'tiktok': 'mm'},
        ),
      );
      expect(p['tags'], ['a']);
      expect(p['redes_sociais'], {'instagram': 'novo', 'tiktok': 'mm'});
      expect(p.containsKey('interesses'), isFalse);
    });
  });

  group('criação', () {
    test('só envia o que foi preenchido', () {
      final p = montarPayloadCriacao(
        const MunicipeFormValores(
          nome: ' Ana ',
          telefone: '71988887777',
          nivelApoio: 'high',
          voluntario: true,
        ),
      );
      expect(p, {
        'nome': 'Ana',
        'telefone': '71988887777',
        'nivel_apoio': 'high',
        'voluntario': true,
      });
    });
  });

  test('lerRendaDigitada aceita formatos brasileiros', () {
    expect(lerRendaDigitada('1.500,50'), 1500.5);
    expect(lerRendaDigitada('1500.50'), 1500.5);
    expect(lerRendaDigitada('R\$ 2000'), 2000);
    expect(lerRendaDigitada('abc'), isNull);
    expect(lerRendaDigitada(''), isNull);
  });
}
