import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_kpis_model.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/kanban_logica.dart';

DemandaResumo _d(int id, String status, {bool atrasada = false}) =>
    DemandaResumo(
      id: id,
      protocolo: 'P$id',
      titulo: 't$id',
      area: 'geral',
      status: status,
      prioridade: 'media',
      canal: 'app',
      atrasada: atrasada,
    );

void main() {
  test('agruparPorStatus mantém todas as colunas e a ordem', () {
    final m = agruparPorStatus([
      _d(1, 'nova'),
      _d(2, 'concluida'),
      _d(3, 'nova'),
    ]);
    expect(m.keys.length, 6);
    expect(m['nova']!.map((e) => e.id), [1, 3]);
    expect(m['cancelada'], isEmpty);
  });

  test('moverNaColuna move para o topo e zera atraso ao concluir', () {
    final m = agruparPorStatus([
      _d(1, 'nova', atrasada: true),
      _d(2, 'em_analise'),
    ]);
    final r = moverNaColuna(m, 1, 'concluida');
    expect(r['nova'], isEmpty);
    expect(r['concluida']!.single.atrasada, isFalse);
    expect(identical(moverNaColuna(m, 1, 'nova'), m), isTrue);
    expect(identical(moverNaColuna(m, 99, 'nova'), m), isTrue);
  });

  test('moverContador não fica negativo', () {
    expect(moverContador({'nova': 0, 'concluida': 2}, 'nova', 'concluida'), {
      'nova': 0,
      'concluida': 3,
    });
  });

  test('deveOferecerAviso exige prévia e telefone', () {
    expect(deveOferecerAviso(previa: 'Olá', telefone: '7199'), isTrue);
    expect(deveOferecerAviso(previa: '', telefone: '7199'), isFalse);
    expect(deveOferecerAviso(previa: 'Olá', telefone: null), isFalse);
  });

  test('restantesNaColuna', () {
    expect(restantesNaColuna(252, 30), 222);
    expect(restantesNaColuna(10, 10), 0);
  });

  test('DemandaKpis.fromJson tolera campos ausentes e tipos mistos', () {
    final k = DemandaKpis.fromJson({
      'abertas': 5,
      'atrasadas': '2',
      'tempoMedioDias': 3.5,
      'porResponsavel': [
        {'id': null, 'nome': 'Sem responsável', 'abertas': 3, 'atrasadas': 1},
      ],
      'evolucao': [
        {'semana': '2026-11-02', 'criadas': 4, 'concluidas': 1},
      ],
    });
    expect(k.atrasadas, 2);
    expect(k.tempoMedioDias, 3.5);
    expect(k.porResponsavel.single.id, isNull);
    expect(k.evolucao.single.rotulo, '02/11');
    expect(DemandaKpis.fromJson({}).porBairro, isEmpty);
  });
}
