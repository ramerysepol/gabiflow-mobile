import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/emendas_vocabulario.dart';
import 'package:gabiflow_mobile/features/emendas/domain/filtros_destinacao.dart';
import 'package:gabiflow_mobile/features/emendas/domain/kanban_logica.dart';

void main() {
  test('sem filtro de status consulta todas as colunas do Kanban', () {
    expect(colunasConsultadas(const []), statusKanban);
  });

  test('filtro de status limita as colunas, na ordem do Kanban', () {
    expect(colunasConsultadas(['paga', 'solicitada']), ['solicitada', 'paga']);
    expect(colunasConsultadas(['inexistente']), statusKanban);
  });

  test('cada coluna pede só o próprio status, com limite e página', () {
    const base = FiltrosDestinacao(busca: 'ponte', ordem: '-valor', ano: 2026);
    final f = filtrosDaColuna(base, 'paga', 2);
    final q = f.toQuery();
    expect(q['status'], 'paga');
    expect(q['limit'], limiteColunaKanban);
    expect(q['page'], 2);
    expect(q['q'], 'ponte');
    expect(q['ordem'], '-valor');
    expect(q['ano'], 2026);
  });

  test('paginação por coluna', () {
    expect(proximaPaginaColuna(0), 1);
    expect(proximaPaginaColuna(limiteColunaKanban), 2);
    expect(proximaPaginaColuna(limiteColunaKanban * 2), 3);
    expect(colunaTemMais(30, 31), isTrue);
    expect(colunaTemMais(31, 31), isFalse);
  });
}
