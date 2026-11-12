import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_filters.dart';
import 'package:gabiflow_mobile/features/constituents/domain/envio_em_massa.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtro_avancado.dart';

void main() {
  mainModos();
  const vazio = ConstituentFilters.vazios;
  bool entende(ConstituentFilters f, {String? busca}) =>
      filtroEntendidoPeloEnvioLegado(f, busca: busca);

  group('filtroEntendidoPeloEnvioLegado', () {
    test('filtros simples compatíveis', () {
      expect(entende(vazio), isTrue);
      expect(entende(vazio.copyWith(tags: ['vip'])), isTrue);
      expect(entende(vazio.copyWith(aniversariantes: 'hoje')), isTrue);
      expect(entende(vazio.copyWith(aniversariantes: 'mes')), isTrue);
      expect(
        entende(vazio.copyWith(tags: ['vip'], aniversariantes: 'mes')),
        isTrue,
      );
    });

    test('nível de apoio nunca é compatível (caso grave)', () {
      for (final n in ['high', 'medium', 'low', 'alto', 'neutral', 'x']) {
        final f = vazio.copyWith(nivelApoio: n);
        expect(entende(f), isFalse, reason: n);
        expect(f.compativelComEnvioEmMassa, isFalse);
        expect(entende(f.copyWith(tags: ['a'])), isFalse);
      }
    });

    test('busca por texto exige ids', () {
      expect(entende(vazio, busca: 'maria'), isFalse);
      expect(entende(vazio.copyWith(tags: ['a']), busca: 'x'), isFalse);
      expect(entende(vazio, busca: '   '), isTrue);
    });

    test('sorteio exige ids', () {
      expect(entende(vazio.copyWith(linhaSorteio: 5)), isFalse);
    });

    test('filtros avançados exigem ids', () {
      final f = vazio.copyWith(
        avancados: [
          const FiltroAvancado(
            id: '1',
            campo: 'city',
            operador: 'equals',
            valor: 'x',
          ),
        ],
      );
      expect(entende(f), isFalse);
    });

    test('cada filtro simples não entendido exige ids', () {
      final casos = <ConstituentFilters>[
        vazio.copyWith(cidade: 'Salvador'),
        vazio.copyWith(estado: 'BA'),
        vazio.copyWith(bairro: 'Pituba'),
        vazio.copyWith(voluntarios: true),
        vazio.copyWith(apenasCelularValido: true),
        vazio.copyWith(representanteId: 3),
        vazio.copyWith(tags: ['a', 'b']),
        vazio.copyWith(whatsappBloqueado: false),
        vazio.copyWith(
          modoAniversario: ModoAniversario.dia,
          aniversarioDia: '05/03',
        ),
        vazio.copyWith(
          modoAniversario: ModoAniversario.intervalo,
          aniversarioDe: '01/03',
          aniversarioAte: '10/03',
        ),
        vazio.copyWith(aniversariantes: 'semana'),
      ];
      for (final f in casos) {
        expect(entende(f), isFalse, reason: f.quantidadeAtivos.toString());
      }
    });

    test('combinação com filtro compatível + incompatível é incompatível', () {
      expect(entende(vazio.copyWith(tags: ['a'], cidade: 'Salvador')), isFalse);
    });
  });

  group('contagem', () {
    test('sorteio espera 1; demais o total da lista', () {
      expect(destinatariosEsperados(totalLista: 50, sorteio: true), 1);
      expect(destinatariosEsperados(totalLista: 50, sorteio: false), 50);
    });

    test('bloqueia divergência, lista não carregada e excesso', () {
      expect(validarContagemEnvio(esperado: 10, resolvido: 10), isNull);
      expect(validarContagemEnvio(esperado: 10, resolvido: 12), isNotNull);
      expect(validarContagemEnvio(esperado: 0, resolvido: 0), isNotNull);
      expect(validarContagemEnvio(esperado: 1001, resolvido: 1001), isNotNull);
      expect(validarContagemEnvio(esperado: 1000, resolvido: 1000), isNull);
    });
  });
}

void mainModos() {
  const vazio = ConstituentFilters.vazios;
  group('corpoDestinatarios', () {
    test('sem critério nenhum: todos, nunca filtros vazios', () {
      expect(corpoDestinatarios(filtros: vazio), {'todos': true});
      expect(modoDoEnvio(filtros: vazio), ModoEnvio.todos);
    });
    test('filtro da lista branca', () {
      expect(
        corpoDestinatarios(
          filtros: vazio.copyWith(tags: ['vip'], aniversariantes: 'mes'),
        ),
        {
          'filtros': {'tag': 'vip', 'aniversariantes': 'mes'},
        },
      );
    });
    test('ids têm prioridade', () {
      expect(corpoDestinatarios(ids: [1, 2], filtros: vazio), {
        'ids': [1, 2],
      });
    });
    test('busca, sorteio e nível de apoio sem ids lançam erro', () {
      expect(
        () => corpoDestinatarios(filtros: vazio, busca: 'maria'),
        throwsException,
      );
      expect(
        () => corpoDestinatarios(filtros: vazio.copyWith(linhaSorteio: 3)),
        throwsException,
      );
      expect(
        () => corpoDestinatarios(filtros: vazio.copyWith(nivelApoio: 'high')),
        throwsException,
      );
    });
    test('ids vazio com filtro incompatível também lança', () {
      expect(
        () => corpoDestinatarios(
          ids: const [],
          filtros: vazio.copyWith(cidade: 'X'),
        ),
        throwsException,
      );
    });
  });
}
