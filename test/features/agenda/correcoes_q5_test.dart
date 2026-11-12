import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ordenacao_eventos.dart';
import 'package:gabiflow_mobile/features/agenda/domain/participantes_evento.dart';

EventModel _ev({required String inicio, String? fim, bool diaTodo = false}) =>
    EventModel.fromJson({
      'id': 1,
      'title': 'E',
      'start_date': inicio,
      'end_date': fim,
      'dia_todo': diaTodo,
    });

void main() {
  test('dia inteiro sem término segue "próximo" até o fim do dia', () {
    final e = _ev(inicio: '2026-11-11T00:00:00', diaTodo: true);
    final ordem = ordenarOcorrenciasVinculadas([e], DateTime(2026, 11, 11, 15));
    expect(ordem.single.fim.isBefore(DateTime(2026, 11, 11, 15)), isFalse);
    final depois = ordenarOcorrenciasVinculadas([
      e,
    ], DateTime(2026, 11, 12, 0, 1));
    expect(depois.single.fim.isBefore(DateTime(2026, 11, 12, 0, 1)), isTrue);
  });

  test('lista simples: dia inteiro sem término ainda é próximo à tarde', () {
    final e = _ev(inicio: '2026-11-11T00:00:00', diaTodo: true);
    final agora = DateTime(2026, 11, 11, 15);
    final outro = _ev(inicio: '2026-11-10T09:00:00');
    final r = ordenarProximosEPassados([outro, e], agora);
    expect(r.first.startDate, e.startDate); // o do dia vem antes do passado
  });

  test('evento a mais de 3 anos aparece', () {
    final e = _ev(inicio: '2031-05-10T10:00:00');
    final r = ordenarOcorrenciasVinculadas([e], DateTime(2026, 11, 11));
    expect(r, hasLength(1));
    expect(r.single.inicio.year, 2031);
  });

  test('participante existente com e-mail/telefone apagados envia null', () {
    const p = ParticipanteForm(
      idServidor: '7',
      nome: 'Ana',
      telefone: '  ',
      email: '',
    );
    final c = p.paraCorpo();
    expect(c.containsKey('email'), isTrue);
    expect(c['email'], isNull);
    expect(c.containsKey('telefone'), isTrue);
    expect(c['telefone'], isNull);
  });

  test('participante novo vazio omite os campos', () {
    const p = ParticipanteForm(nome: 'Bia');
    final c = p.paraCorpo();
    expect(c.containsKey('email'), isFalse);
    expect(c.containsKey('telefone'), isFalse);
  });
}
