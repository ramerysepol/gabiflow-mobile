import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/indicadores_agenda.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ocorrencias.dart';
import 'package:gabiflow_mobile/features/agenda/domain/visao_agenda.dart';

EventModel ev(
  String id,
  DateTime ini,
  DateTime? fim, {
  bool diaTodo = false,
  String? regra,
  bool google = false,
}) => EventModel(
  id: id,
  titulo: id,
  startDate: ini.toUtc().toIso8601String(),
  endDate: fim?.toUtc().toIso8601String(),
  diaTodo: diaTodo,
  recurrenceRule: regra,
  sincronizadoGoogle: google,
);

void main() {
  group('intervalos', () {
    test('semana comeca no domingo', () {
      final i = intervaloDaVisao(VisaoAgenda.semana, DateTime(2026, 11, 11));
      expect(i.inicio, DateTime(2026, 11, 8));
      expect(i.fim, DateTime(2026, 11, 15));
    });

    test('mes e dia', () {
      final m = intervaloDaVisao(VisaoAgenda.mes, DateTime(2026, 12, 15));
      expect(m.inicio, DateTime(2026, 12, 1));
      expect(m.fim, DateTime(2027, 1, 1));
      final d = intervaloDaVisao(VisaoAgenda.dia, DateTime(2026, 11, 11, 15));
      expect(d.fim.difference(d.inicio).inHours, 24);
    });

    test('deslocar foco', () {
      expect(
        deslocarFoco(VisaoAgenda.mes, DateTime(2026, 12, 20), 1),
        DateTime(2027, 1, 1),
      );
      expect(
        deslocarFoco(VisaoAgenda.semana, DateTime(2026, 11, 11), -1),
        DateTime(2026, 11, 4),
      );
      expect(
        deslocarFoco(VisaoAgenda.dia, DateTime(2026, 11, 30), 1),
        DateTime(2026, 12, 1),
      );
    });

    test('janela do mes cobre a semana que cruza o mes', () {
      final j = janelaDoMes(DateTime(2026, 11, 11));
      expect(
        j.cobre(intervaloDaVisao(VisaoAgenda.semana, DateTime(2026, 11, 1))),
        isTrue,
      );
      expect(
        j.cobre(intervaloDaVisao(VisaoAgenda.mes, DateTime(2026, 12, 1))),
        isFalse,
      );
    });
  });

  group('posicionarNaGrade', () {
    final dia = DateTime(2026, 11, 11);

    test('divide a largura entre eventos sobrepostos', () {
      final a = ev(
        'a',
        DateTime(2026, 11, 11, 9),
        DateTime(2026, 11, 11, 10, 30),
      );
      final b = ev('b', DateTime(2026, 11, 11, 10), DateTime(2026, 11, 11, 11));
      final c = ev('c', DateTime(2026, 11, 11, 14), DateTime(2026, 11, 11, 15));
      final pos = posicionarNaGrade(
        expandirEventos([a, b, c], dia, somarDias(dia, 1)),
        dia,
      );
      final pa = pos.firstWhere((p) => p.ocorrencia.evento.id == 'a');
      final pb = pos.firstWhere((p) => p.ocorrencia.evento.id == 'b');
      final pc = pos.firstWhere((p) => p.ocorrencia.evento.id == 'c');
      expect(pa.totalColunas, 2);
      expect(pb.totalColunas, 2);
      expect(pa.coluna, isNot(pb.coluna));
      expect(pc.totalColunas, 1);
      expect(pa.topoMin, 9 * 60);
      expect(pa.alturaMin, 90);
    });

    test('altura minima e dia inteiro fora da grade', () {
      final curto = ev(
        'x',
        DateTime(2026, 11, 11, 8),
        DateTime(2026, 11, 11, 8, 5),
      );
      final todo = ev('t', DateTime(2026, 11, 11), null, diaTodo: true);
      final pos = posicionarNaGrade(
        expandirEventos([curto, todo], dia, somarDias(dia, 1)),
        dia,
      );
      expect(pos.length, 1);
      expect(pos.single.alturaMin, alturaMinimaMin);
    });

    test('evento que atravessa a meia-noite e cortado no dia', () {
      final e = ev('n', DateTime(2026, 11, 10, 22), DateTime(2026, 11, 11, 2));
      final pos = posicionarNaGrade(
        expandirEventos([e], dia, somarDias(dia, 1)),
        dia,
      );
      expect(pos.single.topoMin, 0);
      expect(pos.single.alturaMin, 120);
    });
  });

  group('agruparPorDia', () {
    test('evento de varios dias aparece em cada dia', () {
      final e = ev('m', DateTime(2026, 11, 10, 20), DateTime(2026, 11, 12, 10));
      final mapa = agruparPorDia(
        expandirEventos([e], DateTime(2026, 11, 1), DateTime(2026, 12, 1)),
      );
      expect(mapa.keys.map((d) => d.day), [10, 11, 12]);
    });
  });

  group('indicadores', () {
    test('conta hoje, semana, mes, recorrentes e sincronizados', () {
      final agora = DateTime(2026, 11, 11, 12); // quarta
      final eventos = [
        ev(
          'hoje',
          DateTime(2026, 11, 11, 9),
          DateTime(2026, 11, 11, 10),
          google: true,
        ),
        ev('semana', DateTime(2026, 11, 13, 9), null),
        ev('mes', DateTime(2026, 11, 25, 9), null),
        ev('rec', DateTime(2026, 11, 2, 9), null, regra: 'FREQ=WEEKLY'),
      ];
      final i = calcularIndicadores(
        eventos: eventos,
        janela: janelaDoMes(agora),
        agora: agora,
      );
      expect(i.hoje, 1);
      // Semana de 8 a 14/11: hoje, sexta e a segunda 9/11 da serie semanal.
      expect(i.semana, 3);
      // Mes: 3 eventos simples + 5 segundas da serie (2, 9, 16, 23 e 30).
      expect(i.mes, 8);
      expect(i.recorrentes, 1);
      expect(i.sincronizados, 1);
    });

    test('periodo fora da janela carregada vira nulo', () {
      final agora = DateTime(2026, 11, 11);
      final i = calcularIndicadores(
        eventos: const [],
        janela: janelaDoMes(DateTime(2027, 3, 1)),
        agora: agora,
      );
      expect(i.hoje, isNull);
      expect(i.mes, isNull);
    });
  });
}
