import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ordenacao_eventos.dart';

EventModel _ev(
  String id,
  DateTime ini, {
  String? regra,
  List<String> excecoes = const [],
}) => EventModel(
  id: id,
  titulo: id,
  startDate: ini.toIso8601String(),
  endDate: ini.add(const Duration(hours: 1)).toIso8601String(),
  recurrenceRule: regra,
  recurrenceExceptionDates: excecoes,
);

void main() {
  final agora = DateTime(2026, 11, 11, 12); // quarta-feira

  test('série diária iniciada no passado conta como próxima', () {
    final r = ordenarOcorrenciasVinculadas([
      _ev('serie', DateTime(2026, 9, 1, 9), regra: 'FREQ=DAILY'),
      _ev('futuro', DateTime(2026, 11, 20, 9)),
    ], agora);
    expect(r.map((o) => o.evento.id), ['serie', 'futuro']);
    expect(r.first.inicio, DateTime(2026, 11, 12, 9));
    expect(r.first.recorrente, isTrue);
  });

  test('respeita dias de exceção', () {
    final r = ordenarOcorrenciasVinculadas([
      _ev(
        'serie',
        DateTime(2026, 9, 1, 9),
        regra: 'FREQ=DAILY',
        excecoes: ['2026-11-12'],
      ),
    ], agora);
    expect(r.single.inicio, DateTime(2026, 11, 13, 9));
  });

  test('série encerrada vai para passados com a última ocorrência', () {
    final r = ordenarOcorrenciasVinculadas([
      _ev('fim', DateTime(2026, 10, 1, 9), regra: 'FREQ=DAILY;COUNT=3'),
    ], agora);
    expect(r.single.inicio, DateTime(2026, 10, 3, 9));
    expect(r.single.fim.isBefore(agora), isTrue);
  });

  test('evento simples passado continua passado', () {
    final r = ordenarOcorrenciasVinculadas([
      _ev('a', DateTime(2026, 11, 1, 9)),
    ], agora);
    expect(r.single.recorrente, isFalse);
    expect(r.single.fim.isBefore(agora), isTrue);
  });
}
