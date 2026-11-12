import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/domain/agendar_visita.dart';

void main() {
  final ini = DateTime(2026, 11, 20, 10);
  final fim = DateTime(2026, 11, 20, 11);

  test('visita leva eleitor_id além do participante', () {
    final c = montarEventoVisita(
      eleitorId: 42,
      nome: 'Maria',
      inicio: ini,
      fim: fim,
      telefone: '7199',
    );
    expect(c['eleitor_id'], 42);
    expect((c['participants'] as List).single['nome'], 'Maria');
  });

  test('sem id válido não envia eleitor_id', () {
    expect(
      montarEventoVisita(
        nome: 'M',
        inicio: ini,
        fim: fim,
      ).containsKey('eleitor_id'),
      isFalse,
    );
    expect(
      montarEventoVisita(
        eleitorId: 0,
        nome: 'M',
        inicio: ini,
        fim: fim,
      ).containsKey('eleitor_id'),
      isFalse,
    );
  });
}
