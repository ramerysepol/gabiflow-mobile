import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/config_recorrencia.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ocorrencias.dart';
import 'package:gabiflow_mobile/features/agenda/domain/regra_recorrencia.dart';

void main() {
  group('RegraRecorrencia', () {
    test('le e reescreve o formato do painel', () {
      for (final r in [
        'FREQ=DAILY',
        'FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261220T235959Z',
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=TU',
        'FREQ=MONTHLY;COUNT=10',
        'FREQ=YEARLY',
      ]) {
        expect(RegraRecorrencia.tentarLer(r)!.paraRrule(), r);
      }
    });

    test('ignora frequencia nao suportada e vazio', () {
      expect(RegraRecorrencia.tentarLer('FREQ=HOURLY'), isNull);
      expect(RegraRecorrencia.tentarLer(''), isNull);
      expect(RegraRecorrencia.tentarLer(null), isNull);
    });

    test('aceita prefixo RRULE: e DTSTART do Google', () {
      final r = RegraRecorrencia.tentarLer(
        'DTSTART:20261101T120000Z\nRRULE:FREQ=WEEKLY;BYDAY=FR',
      );
      expect(r!.dias.single.diaSemana, DateTime.friday);
    });

    test('resumo legivel', () {
      expect(
        RegraRecorrencia.tentarLer(
          'FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261220T235959Z',
        )!.resumo(),
        'Toda segunda e quarta até 20/12/2026',
      );
      expect(
        RegraRecorrencia.tentarLer('FREQ=DAILY')!.resumo(),
        'Todos os dias',
      );
      expect(
        RegraRecorrencia.tentarLer('FREQ=WEEKLY;BYDAY=SA,SU')!.resumo(),
        'Todo sábado e domingo',
      );
      expect(
        RegraRecorrencia.tentarLer('FREQ=WEEKLY;INTERVAL=2;BYDAY=TU')!.resumo(),
        'A cada 2 semanas (terça)',
      );
      expect(
        RegraRecorrencia.tentarLer(
          'FREQ=MONTHLY;COUNT=10',
        )!.resumo(inicio: DateTime(2026, 11, 15)),
        'Todo mês, dia 15, 10 vezes',
      );
      expect(
        RegraRecorrencia.tentarLer(
          'FREQ=WEEKLY',
        )!.resumo(inicio: DateTime(2026, 11, 11)),
        'Toda quarta',
      );
    });
  });

  group('ConfigRecorrencia', () {
    test('gera RRULE igual ao seletor do painel', () {
      expect(const ConfigRecorrencia().paraRrule(), isNull);
      expect(
        const ConfigRecorrencia(preset: PresetRecorrencia.diaria).paraRrule(),
        'FREQ=DAILY',
      );
      expect(
        ConfigRecorrencia(
          preset: PresetRecorrencia.personalizada,
          dias: {DateTime.wednesday, DateTime.monday},
          fim: FimRecorrencia.data,
          ate: DateTime(2026, 12, 20),
        ).paraRrule(),
        'FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261220T235959Z',
      );
      expect(
        const ConfigRecorrencia(
          preset: PresetRecorrencia.personalizada,
          intervalo: 2,
          fim: FimRecorrencia.quantidade,
          quantidade: 6,
        ).paraRrule(),
        'FREQ=WEEKLY;INTERVAL=2;COUNT=6',
      );
    });

    test('hidrata presets como o painel', () {
      expect(
        ConfigRecorrencia.deRrule('FREQ=DAILY').preset,
        PresetRecorrencia.diaria,
      );
      expect(
        ConfigRecorrencia.deRrule('FREQ=WEEKLY').preset,
        PresetRecorrencia.semanal,
      );
      expect(
        ConfigRecorrencia.deRrule('FREQ=WEEKLY;BYDAY=MO').preset,
        PresetRecorrencia.personalizada,
      );
      final c = ConfigRecorrencia.deRrule('FREQ=MONTHLY;COUNT=4');
      expect(c.fim, FimRecorrencia.quantidade);
      expect(c.quantidade, 4);
      expect(ConfigRecorrencia.deRrule(null).repete, isFalse);
    });
  });

  group('gerarOcorrencias', () {
    final seg = DateTime(2026, 11, 2, 9, 30); // segunda-feira

    List<DateTime> gerar(
      String rrule,
      DateTime ini,
      DateTime de,
      DateTime ate,
    ) => gerarOcorrencias(
      inicio: ini,
      regra: RegraRecorrencia.tentarLer(rrule)!,
      de: de,
      ate: ate,
    );

    test('diaria respeita intervalo', () {
      final r = gerar(
        'FREQ=DAILY;INTERVAL=3',
        seg,
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 12),
      );
      expect(r.map((d) => d.day), [2, 5, 8, 11]);
      expect(r.every((d) => d.hour == 9 && d.minute == 30), isTrue);
    });

    test('semanal com dias da semana, sem ocorrencias antes do inicio', () {
      final r = gerar(
        'FREQ=WEEKLY;BYDAY=MO,WE',
        DateTime(2026, 11, 4, 9, 30),
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 16),
      );
      expect(r.map((d) => d.day), [4, 9, 11]);
    });

    test('semanal sem BYDAY usa o dia do inicio', () {
      final r = gerar(
        'FREQ=WEEKLY',
        seg,
        DateTime(2026, 11, 1),
        DateTime(2026, 12, 1),
      );
      expect(r.map((d) => d.day), [2, 9, 16, 23, 30]);
    });

    test('quinzenal', () {
      final r = gerar(
        'FREQ=WEEKLY;INTERVAL=2',
        seg,
        DateTime(2026, 11, 1),
        DateTime(2026, 12, 15),
      );
      expect(r.map((d) => d.day), [2, 16, 30, 14]);
    });

    test('COUNT conta desde a primeira ocorrencia, mesmo fora da janela', () {
      final r = gerar(
        'FREQ=DAILY;COUNT=5',
        DateTime(2026, 11, 1, 8),
        DateTime(2026, 11, 4),
        DateTime(2026, 12, 1),
      );
      expect(r.map((d) => d.day), [4, 5]);
    });

    test('UNTIL vale o dia inteiro', () {
      final r = gerar(
        'FREQ=DAILY;UNTIL=20261105T235959Z',
        seg,
        DateTime(2026, 11, 1),
        DateTime(2026, 12, 1),
      );
      expect(r.map((d) => d.day), [2, 3, 4, 5]);
    });

    test('mensal pula meses sem o dia (31)', () {
      final r = gerar(
        'FREQ=MONTHLY',
        DateTime(2026, 1, 31, 10),
        DateTime(2026, 1, 1),
        DateTime(2026, 6, 1),
      );
      expect(r.map((d) => d.month), [1, 3, 5]);
    });

    test('mensal por ordinal (1a segunda)', () {
      final r = gerar(
        'FREQ=MONTHLY;BYDAY=1MO',
        DateTime(2026, 11, 2, 9),
        DateTime(2026, 11, 1),
        DateTime(2027, 2, 1),
      );
      expect(r.map((d) => [d.month, d.day]), [
        [11, 2],
        [12, 7],
        [1, 4],
      ]);
    });

    test('anual e salto longe do inicio', () {
      final r = gerar(
        'FREQ=YEARLY',
        DateTime(2020, 5, 10, 8),
        DateTime(2026, 1, 1),
        DateTime(2028, 1, 1),
      );
      expect(r.map((d) => d.year), [2026, 2027]);
      final d = gerar(
        'FREQ=DAILY',
        DateTime(2020, 1, 1, 8),
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 13),
      );
      expect(d.map((x) => x.day), [10, 11, 12]);
    });
  });

  group('expandirEventos', () {
    test('mantem duracao e marca recorrente', () {
      final lista = expandirEventos(
        [
          _evento(
            '1',
            '2026-11-02T12:00:00.000Z',
            fim: '2026-11-02T13:30:00.000Z',
            regra: 'FREQ=WEEKLY',
          ),
          _evento('2', '2026-11-05T15:00:00.000Z'),
        ],
        DateTime.utc(2026, 11, 1).toLocal(),
        DateTime.utc(2026, 11, 20).toLocal(),
      );
      expect(lista.where((o) => o.evento.id == '1').length, 3);
      expect(lista.firstWhere((o) => o.evento.id == '1').recorrente, isTrue);
      expect(
        lista.first.fim.difference(lista.first.inicio),
        const Duration(hours: 1, minutes: 30),
      );
      expect(lista.where((o) => o.evento.id == '2').single.recorrente, isFalse);
    });

    test('regra invalida vira evento simples', () {
      final lista = expandirEventos(
        [_evento('1', '2026-11-02T12:00:00.000Z', regra: 'FREQ=HOURLY')],
        DateTime(2026, 10, 1),
        DateTime(2026, 12, 1),
      );
      expect(lista.length, 1);
    });
  });
}

EventModel _evento(String id, String ini, {String? fim, String? regra}) =>
    EventModel(
      id: id,
      titulo: 'Evento $id',
      startDate: ini,
      endDate: fim,
      recurrenceRule: regra,
    );
