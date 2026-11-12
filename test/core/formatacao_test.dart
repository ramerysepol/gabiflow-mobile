import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/formatacao/competencia.dart';
import 'package:gabiflow_mobile/core/formatacao/data_hora.dart';
import 'package:gabiflow_mobile/core/formatacao/moeda.dart';

void main() {
  test('formatarMoeda', () {
    expect(formatarMoeda(1234567.891), 'R\$ 1.234.567,89');
    expect(formatarMoeda(0), 'R\$ 0,00');
    expect(formatarMoeda(null), 'R\$ 0,00');
    expect(formatarMoeda(-1500.5), '-R\$ 1.500,50');
    expect(formatarMoeda(999.999), 'R\$ 1.000,00');
  });
  test('formatarMoedaCompacta', () {
    expect(formatarMoedaCompacta(950), 'R\$ 950');
    expect(formatarMoedaCompacta(1200), 'R\$ 1,2 mil');
    expect(formatarMoedaCompacta(1200000), 'R\$ 1,2 mi');
    expect(formatarMoedaCompacta(3e6), 'R\$ 3 mi');
    expect(formatarMoedaCompacta(2.5e9), 'R\$ 2,5 bi');
    expect(formatarMoedaCompacta(-1200000), '-R\$ 1,2 mi');
    expect(formatarMoedaCompacta(0), 'R\$ 0');
  });
  test('numeroDe', () {
    expect(numeroDe('1234.50'), 1234.5);
    expect(numeroDe('12,5'), 12.5);
    expect(numeroDe(7), 7);
    expect(numeroDe(null), 0);
    expect(numeroDe('abc'), 0);
  });
  test('datas', () {
    expect(formatarData(DateTime(2026, 11, 5)), '05/11/2026');
    expect(formatarData(null), '-');
    expect(formatarDataHora(DateTime(2026, 1, 2, 3, 4)), '02/01/2026 03:04');
    expect(lerData('2026-11-05'), DateTime(2026, 11, 5));
    expect(lerData(''), isNull);
    expect(lerData(3), isNull);
  });
  test('competencia', () {
    expect(rotuloCompetencia('2026-11'), 'nov/2026');
    expect(rotuloCompetencia('xx'), 'xx');
    expect(competenciaAnterior('2026-01'), '2025-12');
    expect(competenciaProxima('2026-12'), '2027-01');
    expect(deslocarCompetencia('2026-11', -12), '2025-11');
    expect(competenciaDe(DateTime(2026, 3, 9)), '2026-03');
    expect(competenciaValida('2026-13'), isFalse);
    expect(competenciaValida('2026-02'), isTrue);
  });
}
