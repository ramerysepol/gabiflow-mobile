import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/abas_dock.dart';

void main() {
  test('tudo liberado mantém a ordem original', () {
    expect(
      abasDoDock(
        central: true,
        municipes: true,
        demandas: true,
        agenda: true,
        eleitoral: true,
      ),
      ['inicio', 'atendimento', 'municipes', 'demandas', 'agenda', 'eleitoral'],
    );
  });
  test('aba sem permissão some; Início sempre fica', () {
    expect(
      abasDoDock(
        central: false,
        municipes: false,
        demandas: true,
        agenda: false,
        eleitoral: false,
      ),
      ['inicio', 'demandas'],
    );
    expect(
      abasDoDock(
        central: false,
        municipes: false,
        demandas: false,
        agenda: false,
        eleitoral: false,
      ),
      ['inicio'],
    );
  });
}
