import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/config_recorrencia.dart';
import 'package:gabiflow_mobile/features/agenda/domain/mover_serie.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ocorrencias.dart';
import 'package:gabiflow_mobile/features/agenda/domain/participantes_evento.dart';

EventModel _evento(Map<String, dynamic> extra) => EventModel.fromJson({
  'id': '1',
  'titulo': 'Reunião',
  'start_date': DateTime(2026, 11, 2, 9).toIso8601String(), // segunda
  'end_date': DateTime(2026, 11, 2, 10).toIso8601String(),
  ...extra,
});

void main() {
  group('participantes', () {
    test('lista inalterada não conta como mudança (ordem irrelevante)', () {
      const a = (nome: 'Ana', telefone: '(71) 9999-0000', email: 'a@x.com');
      const b = (nome: 'Bia', telefone: null, email: null);
      expect(participantesMudaram([a, b], [b, a]), isFalse);
      expect(participantesMudaram([a], [a, b]), isTrue);
      expect(participantesMudaram([a, b], [a]), isTrue);
    });
    test('duplicata por nome+telefone, não por id', () {
      const a = (nome: 'Ana  Souza', telefone: '71 9999-0000', email: null);
      const mesma = (nome: 'ana souza', telefone: '7199990000', email: 'x@y');
      expect(jaTemParticipante([a], mesma), isTrue);
      expect(
        jaTemParticipante(
          [a],
          (nome: 'Ana Souza', telefone: '7188', email: null),
        ),
        isFalse,
      );
    });
    test('modelo lê e-mail e confirmação', () {
      final p = EventParticipantModel.fromJson({
        'id': 3,
        'nome': 'Ana',
        'email': 'a@x.com',
        'confirmado': true,
      });
      expect(p.email, 'a@x.com');
      expect(p.confirmado, isTrue);
    });
  });

  group('mover série', () {
    final quinta = DateTime(2026, 11, 12, 9);
    test('semanal com um dia move o BYDAY', () {
      final p = planejarMoverSerie('FREQ=WEEKLY;BYDAY=MO', quinta);
      expect(p.permitido, isTrue);
      expect(p.novaRegra, 'FREQ=WEEKLY;BYDAY=TH');
    });
    test('mantém intervalo e término', () {
      final p = planejarMoverSerie(
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=MO;UNTIL=20261220T235959Z',
        quinta,
      );
      expect(
        p.novaRegra,
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=TH;UNTIL=20261220T235959Z',
      );
    });
    test('vários dias ou dia do mês bloqueiam', () {
      expect(
        planejarMoverSerie('FREQ=WEEKLY;BYDAY=MO,WE', quinta).permitido,
        isFalse,
      );
      expect(
        planejarMoverSerie('FREQ=MONTHLY;BYDAY=1MO', quinta).permitido,
        isFalse,
      );
      expect(
        planejarMoverSerie('FREQ=MONTHLY;BYMONTHDAY=5', quinta).permitido,
        isFalse,
      );
    });
    test('sem regra ou sem dia fixo não mexe na regra', () {
      expect(planejarMoverSerie(null, quinta).novaRegra, isNull);
      expect(planejarMoverSerie('FREQ=DAILY', quinta).novaRegra, isNull);
      expect(planejarMoverSerie('FREQ=WEEKLY', quinta).permitido, isTrue);
    });
  });

  group('editor de repetição', () {
    test('regra complexa fica somente leitura e volta idêntica', () {
      for (final r in [
        'FREQ=MONTHLY;BYDAY=1MO',
        'FREQ=MONTHLY;BYMONTHDAY=5,20',
        'FREQ=MONTHLY;INTERVAL=2',
        'FREQ=YEARLY;INTERVAL=2',
        'FREQ=DAILY;INTERVAL=3',
      ]) {
        final c = ConfigRecorrencia.deRrule(r);
        expect(c.somenteLeitura, isTrue, reason: r);
        expect(c.paraRrule(), r, reason: r);
      }
    });
    test('regras simples seguem editáveis', () {
      for (final r in [
        'FREQ=DAILY',
        'FREQ=WEEKLY;BYDAY=MO,WE',
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=TU',
        'FREQ=MONTHLY;COUNT=10',
        'FREQ=YEARLY',
      ]) {
        final c = ConfigRecorrencia.deRrule(r);
        expect(c.somenteLeitura, isFalse, reason: r);
        expect(c.paraRrule(), r, reason: r);
      }
    });
  });

  group('exceções de recorrência', () {
    final de = DateTime(2026, 11, 1);
    final ate = DateTime(2026, 12, 1);
    test('datas removidas somem da expansão', () {
      final e = _evento({
        'recurrence_rule': 'FREQ=WEEKLY;BYDAY=MO',
        'recurrence_exception_dates': ['2026-11-09', '2026-11-23T09:00:00'],
      });
      final dias = expandirEventos([e], de, ate).map((o) => o.inicio.day);
      expect(dias, [2, 16, 30]);
    });
    test('campo ausente mantém todas as ocorrências', () {
      final e = _evento({'recurrence_rule': 'FREQ=WEEKLY;BYDAY=MO'});
      expect(e.recurrenceExceptionDates, isEmpty);
      expect(expandirEventos([e], de, ate).length, 5);
    });
  });
}
