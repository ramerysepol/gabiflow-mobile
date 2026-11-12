import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/emendas_datasource.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/destinacao_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/domain/emendas_vocabulario.dart';
import 'package:gabiflow_mobile/features/emendas/domain/filtros_destinacao.dart';
import 'package:gabiflow_mobile/features/emendas/domain/kanban_logica.dart';
import 'package:gabiflow_mobile/features/emendas/presentation/providers/destinacoes_lista_provider.dart';

DestinacaoResumo _item(int id, String status) =>
    DestinacaoResumo.fromJson({'id': id, 'status': status});

/// Servidor falso: [porStatus] itens em cada coluna, páginas de
/// [limiteColunaKanban], respeitando `status`, `page` e `limit` do filtro.
class _FakeDs implements EmendasDataSource {
  _FakeDs(this.porStatus);
  final Map<String, int> porStatus;
  final consultas = <FiltrosDestinacao>[];
  Completer<void>? segurar;

  @override
  Future<ListaDestinacoes> listar(FiltrosDestinacao f) async {
    consultas.add(f);
    await segurar?.future;
    final st = f.status.single;
    final total = porStatus[st] ?? 0;
    final ini = (f.pagina - 1) * f.limite;
    final fim = (ini + f.limite).clamp(0, total);
    return ListaDestinacoes(
      items: [
        for (var i = ini; i < fim; i++)
          _item(st.hashCode % 1000 * 1000 + i, st),
      ],
      total: total,
      pagina: f.pagina,
      limite: f.limite,
      contadores: ContadoresDestinacoes(porStatus: porStatus),
    );
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test(
    'Kanban com mais de 200 destinações: as últimas colunas não somem',
    () async {
      // 250 só em "solicitada": o limite único de 200 cortaria "paga".
      final ds = _FakeDs({'solicitada': 250, 'paga': 7, 'cancelada': 3});
      final n = DestinacoesNotifier(ds);
      n.iniciar(const FiltrosDestinacao());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      // Uma consulta por coluna do Kanban.
      expect(ds.consultas.length, statusKanban.length);
      expect(ds.consultas.every((f) => f.limite == limiteColunaKanban), isTrue);
      final s = n.state;
      expect(s.items.where((d) => d.status == 'paga').length, 7);
      expect(s.items.where((d) => d.status == 'cancelada').length, 3);
      expect(
        s.items.where((d) => d.status == 'solicitada').length,
        limiteColunaKanban,
      );
      expect(s.totaisColuna['solicitada'], 250);
      expect(s.total, 260);
      n.dispose();
    },
  );

  test('carregar mais busca a próxima página só da coluna', () async {
    final ds = _FakeDs({'solicitada': 70});
    final n = DestinacoesNotifier(ds);
    n.iniciar(const FiltrosDestinacao());
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    ds.consultas.clear();

    await n.carregarMaisColuna('solicitada');
    expect(ds.consultas.single.pagina, 2);
    expect(ds.consultas.single.status, ['solicitada']);
    expect(
      n.state.items.where((d) => d.status == 'solicitada').length,
      limiteColunaKanban * 2,
    );
    await n.carregarMaisColuna('solicitada');
    await n.carregarMaisColuna('solicitada'); // já tem tudo: não consulta
    expect(n.state.items.where((d) => d.status == 'solicitada').length, 70);
    expect(ds.consultas.length, 2);
    n.dispose();
  });

  test(
    'resposta que chega depois do dispose não lança (state= após await)',
    () async {
      final ds = _FakeDs({'solicitada': 5})..segurar = Completer<void>();
      final n = DestinacoesNotifier(ds);
      final erros = <Object>[];
      await runZonedGuarded(() async {
        n.iniciar(const FiltrosDestinacao());
        await Future<void>.delayed(Duration.zero);
        n.dispose(); // a tela fechou com a requisição em voo
        ds.segurar!.complete();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }, (e, _) => erros.add(e));
      expect(erros, isEmpty);
    },
  );
}
