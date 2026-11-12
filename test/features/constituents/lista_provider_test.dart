import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/datasources/constituent_remote_datasource.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_filters.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_model.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/providers/constituent_provider.dart';

class _Fake implements ConstituentRemoteDataSource {
  final pendentes = <({String? busca, Completer<ConstituentListResponse> c})>[];
  bool falhar = false;

  @override
  Future<ConstituentListResponse> getConstituents({
    int page = 1,
    int limit = 20,
    String? search,
    ConstituentFilters filters = ConstituentFilters.vazios,
  }) {
    if (falhar) return Future.error(Exception('boom'));
    final c = Completer<ConstituentListResponse>();
    pendentes.add((busca: search, c: c));
    return c.future;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ConstituentListResponse _resp(String nome, int total) =>
    ConstituentListResponse(
      items: [
        ConstituentModel.fromJson({'id': '1', 'nome': nome}),
      ],
      total: total,
      page: 1,
      limit: 20,
      hasMore: false,
    );

void main() {
  test('busca nova durante requisição em andamento não é descartada', () async {
    final ds = _Fake();
    final n = ConstituentListNotifier(ds); // 1ª requisição (sem busca)
    final f = n.search('maria'); // chega com a primeira em andamento
    expect(ds.pendentes.length, 2);
    ds.pendentes[1].c.complete(_resp('Maria', 1));
    await f;
    // a resposta antiga (sem filtro) chega depois e deve ser ignorada
    ds.pendentes[0].c.complete(_resp('Todos', 99));
    await Future<void>.delayed(Duration.zero);
    expect(n.state.items.single.nome, 'Maria');
    expect(n.state.total, 1);
    expect(n.state.isLoading, isFalse);
  });

  test('erro é limpo na requisição seguinte bem-sucedida', () async {
    final ds = _Fake()..falhar = true;
    final n = ConstituentListNotifier(ds);
    await Future<void>.delayed(Duration.zero);
    expect(n.state.error, isNotNull);
    ds.falhar = false;
    final f = n.refresh();
    ds.pendentes.last.c.complete(_resp('Ana', 1));
    await f;
    expect(n.state.error, isNull);
    expect(n.state.items, hasLength(1));
  });
}
