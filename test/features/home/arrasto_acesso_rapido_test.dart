import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/arrasto_acesso_rapido.dart';
import 'package:gabiflow_mobile/features/home/domain/arrasto_geometria.dart';
import 'package:gabiflow_mobile/features/home/domain/dica_arrasto.dart';

List<String> lista(int n) => [for (var i = 0; i < n; i++) 'a$i'];

void main() {
  group('inserir', () {
    for (var n = 0; n <= 5; n++) {
      for (var pos = 0; pos <= n; pos++) {
        test('$n itens, soltar na posicao $pos', () {
          final ids = lista(n);
          final r = aplicarSoltar(ids, 'novo', AlvoLacuna(pos));
          expect(r.mudou, isTrue);
          expect(r.recusa, isNull);
          expect(r.ids.length, n + 1);
          expect(r.ids[pos], 'novo');
          expect(r.ids.where((e) => e != 'novo').toList(), ids);
        });
      }
    }
    test('indice fora da faixa e'
        ' ajustado', () {
      expect(aplicarSoltar(['a'], 'x', const AlvoLacuna(9)).ids, ['a', 'x']);
      expect(aplicarSoltar(['a'], 'x', const AlvoLacuna(-3)).ids, ['x', 'a']);
    });
  });

  group('mover item ja presente', () {
    test('nao duplica e reposiciona', () {
      final r = aplicarSoltar(['a', 'b', 'c'], 'a', const AlvoLacuna(2));
      expect(r.ids, ['b', 'c', 'a']);
      expect(r.mudou, isTrue);
      expect(aplicarSoltar(['a', 'b', 'c'], 'c', const AlvoLacuna(0)).ids, [
        'c',
        'a',
        'b',
      ]);
    });
    test('mesma posicao nao muda', () {
      final r = aplicarSoltar(['a', 'b', 'c'], 'b', const AlvoLacuna(1));
      expect(r.mudou, isFalse);
      expect(r.ids, ['a', 'b', 'c']);
    });
    test('cheio: mover continua permitido', () {
      final r = aplicarSoltar(lista(6), 'a0', const AlvoLacuna(5));
      expect(r.ids.length, 6);
      expect(r.ids.last, 'a0');
    });
    test('cheio: soltar sobre outro atalho de um presente tambem move', () {
      final r = aplicarSoltar(lista(6), 'a5', const AlvoSubstituir(1));
      expect(r.ids, ['a0', 'a5', 'a1', 'a2', 'a3', 'a4']);
    });
  });

  group('lista cheia (6)', () {
    test('soltar sobre atalho substitui', () {
      final r = aplicarSoltar(lista(6), 'novo', const AlvoSubstituir(3));
      expect(r.mudou, isTrue);
      expect(r.ids.length, 6);
      expect(r.ids[3], 'novo');
      expect(r.ids.contains('a3'), isFalse);
    });
    test('soltar entre atalhos recusa por limite', () {
      final r = aplicarSoltar(lista(6), 'novo', const AlvoLimite());
      expect(r.recusa, MotivoRecusaArrasto.limite);
      expect(r.mudou, isFalse);
      expect(r.ids, lista(6));
    });
    test('lacuna com lista cheia nunca passa de 6', () {
      final r = aplicarSoltar(lista(6), 'novo', const AlvoLacuna(2));
      expect(r.recusa, MotivoRecusaArrasto.limite);
      expect(r.ids.length, 6);
    });
    test('aviso cita o limite', () {
      expect(
        avisoLimiteArrasto,
        'Limite de 6 atalhos — solte sobre um atalho para substituir',
      );
    });
  });

  group('remover e cancelar', () {
    test('remover tira o atalho', () {
      final r = aplicarSoltar(lista(3), 'a1', const AlvoRemover());
      expect(r.ids, ['a0', 'a2']);
      expect(r.mudou, isTrue);
    });
    test('remover ausente nao muda', () {
      expect(aplicarSoltar(lista(3), 'x', const AlvoRemover()).mudou, isFalse);
    });
    test('alvo nulo cancela sem alterar', () {
      final r = aplicarSoltar(lista(4), 'novo', null);
      expect(r.mudou, isFalse);
      expect(r.recusa, isNull);
      expect(r.ids, lista(4));
    });
  });

  group('decidirAlvo', () {
    const dentro = AcertoGrade(2, sobreCartao: true);
    const entre = AcertoGrade(2, sobreCartao: false);
    AlvoArrasto? d(
      int n,
      String id,
      AcertoGrade? a, {
      bool pode = false,
      bool zona = false,
    }) => decidirAlvo(
      ids: lista(n),
      id: id,
      podeRemover: pode,
      sobreRemover: zona,
      acerto: a,
    );
    test('com espaco: lacuna na celula', () {
      expect(d(3, 'x', dentro), const AlvoLacuna(2));
      expect(d(3, 'x', entre), const AlvoLacuna(2));
    });
    test('cheio: sobre cartao substitui, entre cartoes recusa', () {
      expect(d(6, 'x', dentro), const AlvoSubstituir(2));
      expect(d(6, 'x', entre), const AlvoLimite());
    });
    test('cheio e presente: sempre lacuna', () {
      expect(d(6, 'a1', entre), const AlvoLacuna(2));
    });
    test('fora da grade = nulo; zona remover so se puder', () {
      expect(d(3, 'x', null), isNull);
      expect(d(3, 'a1', null, pode: true, zona: true), const AlvoRemover());
      expect(d(3, 'x', null, pode: false, zona: true), isNull);
    });
  });

  group('previa', () {
    test('novo com espaco abre vaga', () {
      final p = previaDaGrade(lista(3), 'x', const AlvoLacuna(1));
      expect(p.ids, ['a0', 'x', 'a1', 'a2']);
      expect(p.indiceVaga, 1);
      expect(quantidadeSlots(lista(3), 'x'), 4);
    });
    test('cheio: destaca substituir sem mudar a lista', () {
      final p = previaDaGrade(lista(6), 'x', const AlvoSubstituir(4));
      expect(p.ids, lista(6));
      expect(p.indiceSubstituir, 4);
      expect(quantidadeSlots(lista(6), 'x'), 6);
    });
    test('reordenar: demais se acomodam', () {
      final p = previaDaGrade(lista(4), 'a0', const AlvoLacuna(2));
      expect(p.ids, ['a1', 'a2', 'a0', 'a3']);
      expect(p.indiceVaga, 2);
    });
    test('sem alvo: atalho levantado segue marcado onde estava', () {
      expect(previaDaGrade(lista(4), 'a2', null).indiceVaga, 2);
      expect(previaDaGrade(lista(4), 'x', null).indiceVaga, isNull);
    });
  });

  group('rolagem automatica', () {
    double v(double y) => velocidadeRolagem(y: y, topo: 100, base: 700);
    test('zero longe das bordas', () {
      expect(v(400), 0);
      expect(v(100 + zonaRolagemAutomatica), 0);
    });
    test('negativa no topo, positiva na base', () {
      expect(v(110), lessThan(0));
      expect(v(690), greaterThan(0));
    });
    test('proporcional a proximidade e limitada ao maximo', () {
      expect(v(150).abs(), lessThan(v(120).abs()));
      expect(v(100), -velocidadeMaximaRolagem);
      expect(v(50), -velocidadeMaximaRolagem);
      expect(v(700), velocidadeMaximaRolagem);
      expect(v(900), velocidadeMaximaRolagem);
    });
  });

  group('dica', () {
    test('some apos 3 vezes ou depois de arrastar', () {
      expect(deveMostrarDica(null), isTrue);
      expect(deveMostrarDica(2), isTrue);
      expect(deveMostrarDica(vezesMaximasDica), isFalse);
      expect(deveMostrarDica(dicaUsada), isFalse);
    });
  });
}
