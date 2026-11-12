import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/auth/permissoes.dart';
import 'package:gabiflow_mobile/core/theme/app_theme.dart';
import 'package:gabiflow_mobile/features/constituents/data/datasources/constituent_remote_datasource.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_extras.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_model.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtros_query.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/pages/constituents_list_page.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/providers/constituent_provider.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/providers/selecao_municipes_provider.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/widgets/lista/barra_selecao_municipes.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/widgets/lista/folha_aniversario.dart';
import 'package:gabiflow_mobile/features/whatsapp/presentation/widgets/whatsapp_send_sheet.dart';

class _Falso implements ConstituentRemoteDataSource {
  _Falso(this.itens);
  List<ConstituentModel> itens;
  final consultas = <({String? busca, ConstituentFilters filtros})>[];

  /// Total devolvido quando a consulta chega sem filtros nem busca.
  int? totalBase;

  @override
  Future<ConstituentListResponse> getConstituents({
    int page = 1,
    int limit = 20,
    String? search,
    ConstituentFilters filters = ConstituentFilters.vazios,
  }) async {
    consultas.add((busca: search, filtros: filters));
    final vazia = filters.vazio && (search == null || search.isEmpty);
    // Com filtro de aniversário o servidor "não acha ninguém".
    final lista = (!vazia && filters.quantidadeAtivos > 0)
        ? <ConstituentModel>[]
        : itens;
    return ConstituentListResponse(
      items: lista.cast<ConstituentModel>(),
      total: vazia ? (totalBase ?? itens.length) : lista.length,
      page: 1,
      limit: limit,
      hasMore: false,
    );
  }

  @override
  Future<ConstituentFacets> getFacets() async =>
      const ConstituentFacets(tags: [], cidades: [], aniversariantesHoje: 0);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ConstituentModel _m(String id, String nome) =>
    ConstituentModel.fromJson({'id': id, 'nome': nome});

Future<ProviderContainer> _montar(
  WidgetTester t,
  _Falso ds, {
  List<String> permissoes = const ['*'],
  Size tela = const Size(1000, 900),
  bool temaReal = false,
}) async {
  t.view.physicalSize = tela;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final c = ProviderContainer(
    overrides: [
      constituentDataSourceProvider.overrideWithValue(ds),
      permissoesProvider.overrideWithValue(permissoes),
    ],
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: temaReal ? AppTheme.light() : null,
        home: const ConstituentsListPage(),
      ),
    ),
  );
  await t.pumpAndSettle();
  return c;
}

final _campoDaFolha = find.descendant(
  of: find.byType(FolhaAniversario),
  matching: find.byType(TextField),
);
final _botaoEnviar = find.widgetWithIcon(IconButton, Icons.send_rounded);
final _chipAniv = find.text('Aniversariantes');

void main() {
  group('aniversário', () {
    testWidgets('tocar no chip abre a folha e não aplica "hoje" sozinho', (
      t,
    ) async {
      final ds = _Falso([_m('1', 'Ana')]);
      await _montar(t, ds);
      final antes = ds.consultas.length;
      await t.tap(_chipAniv);
      await t.pumpAndSettle();
      expect(find.text('Um dia'), findsOneWidget);
      expect(find.text('Um período'), findsOneWidget);
      expect(find.text('Este mês'), findsOneWidget);
      expect(ds.consultas.length, antes);
      expect(ds.consultas.last.filtros.aniversariantes, isNull);
    });

    testWidgets('aplicar "Um dia" 12/11 envia birthdayType=single', (t) async {
      final ds = _Falso([_m('1', 'Ana')]);
      await _montar(t, ds);
      await t.tap(_chipAniv);
      await t.pumpAndSettle();
      await t.tap(find.text('Um dia'));
      await t.pumpAndSettle();
      await t.enterText(_campoDaFolha, '1211');
      await t.tap(find.text('Aplicar'));
      await t.pumpAndSettle();
      final p = parametrosDaLista(filtros: ds.consultas.last.filtros);
      expect(p['birthdayType'], 'single');
      expect(p['birthdayDate'], '12/11');
      expect(find.text('Aniversário: 12/11'), findsOneWidget);
    });

    testWidgets('dia inexistente mostra erro e não fecha a folha', (t) async {
      final ds = _Falso([_m('1', 'Ana')]);
      await _montar(t, ds);
      final antes = ds.consultas.length;
      await t.tap(_chipAniv);
      await t.pumpAndSettle();
      await t.tap(find.text('Um dia'));
      await t.pumpAndSettle();
      await t.enterText(_campoDaFolha, '3104');
      await t.tap(find.text('Aplicar'));
      await t.pumpAndSettle();
      expect(find.textContaining('não existe'), findsOneWidget);
      expect(ds.consultas.length, antes);
    });

    testWidgets('lista vazia com aniversário: sem "Cadastrar", com ações', (
      t,
    ) async {
      final ds = _Falso([_m('1', 'Ana')]);
      await _montar(t, ds);
      await t.tap(_chipAniv);
      await t.pumpAndSettle();
      await t.tap(find.text('Hoje'));
      await t.pumpAndSettle();
      await t.tap(find.text('Aplicar'));
      await t.pumpAndSettle();
      expect(find.text('Nenhum aniversariante hoje'), findsOneWidget);
      expect(find.text('Cadastrar munícipe'), findsNothing);
      expect(find.text('Escolher outra data'), findsOneWidget);
      expect(find.text('Limpar filtros'), findsOneWidget);

      await t.tap(find.text('Limpar filtros'));
      await t.pumpAndSettle();
      expect(find.text('Ana'), findsOneWidget);
    });

    testWidgets('base vazia sem filtro mostra "Cadastrar munícipe"', (t) async {
      await _montar(t, _Falso([]));
      expect(find.text('Cadastrar munícipe'), findsOneWidget);
    });

    testWidgets('base vazia sem permissão de criar não convida a cadastrar', (
      t,
    ) async {
      await _montar(t, _Falso([]), permissoes: const ['people:list']);
      expect(find.text('Cadastrar munícipe'), findsNothing);
    });
  });

  group('WhatsApp', () {
    final chipZap = find.widgetWithText(GestureDetector, 'WhatsApp');

    testWidgets('chip abre a folha e não abre a confirmação de "todos"', (
      t,
    ) async {
      await _montar(t, _Falso([_m('1', 'Ana'), _m('2', 'Beto')]));
      await t.tap(chipZap);
      await t.pumpAndSettle();
      expect(find.text('Enviar WhatsApp para…'), findsOneWidget);
      expect(find.text('Escolher munícipes'), findsOneWidget);
      expect(
        find.textContaining('tocar e segurar um munícipe'),
        findsOneWidget,
      );
      expect(
        find.textContaining('toque e segure para selecionar'),
        findsOneWidget,
      );
      expect(find.text('Todos os munícipes com telefone (2)'), findsOneWidget);
      expect(find.text('Todos do filtro atual (2)'), findsNothing);
      expect(find.text('Enviar para todos?'), findsNothing);
    });

    testWidgets('"Escolher munícipes" liga a seleção com zero marcados', (
      t,
    ) async {
      final ds = _Falso([_m('1', 'Ana'), _m('2', 'Beto')]);
      final c = await _montar(t, ds);
      await t.tap(chipZap);
      await t.pumpAndSettle();
      await t.tap(find.text('Escolher munícipes'));
      await t.pumpAndSettle();
      expect(c.read(selecaoMunicipesProvider).ligado, isTrue);
      expect(c.read(selecaoMunicipesProvider).ids, isEmpty);
      expect(find.text('Toque nos munícipes para selecionar'), findsOneWidget);
      expect(t.widget<IconButton>(_botaoEnviar).onPressed, isNull);
    });

    testWidgets('marcar dois e enviar usa exatamente esses ids', (t) async {
      final ds = _Falso([_m('1', 'Ana'), _m('2', 'Beto'), _m('3', 'Caio')]);
      final c = await _montar(t, ds);
      c.read(selecaoMunicipesProvider.notifier).ligar();
      await t.pumpAndSettle();
      await t.tap(find.text('Ana'));
      await t.tap(find.text('Caio'));
      await t.pumpAndSettle();
      expect(find.text('2 selecionado(s)'), findsOneWidget);
      await t.tap(_botaoEnviar);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final folha = t.widget<WhatsAppSendSheet>(find.byType(WhatsAppSendSheet));
      expect(folha.ids, [1, 3]);
    });

    testWidgets('"Todos os munícipes" ainda pede confirmação', (t) async {
      await _montar(t, _Falso([_m('1', 'Ana'), _m('2', 'Beto')]));
      await t.tap(chipZap);
      await t.pumpAndSettle();
      await t.tap(find.text('Todos os munícipes com telefone (2)'));
      await t.pumpAndSettle();
      expect(find.text('Enviar para todos?'), findsOneWidget);
      expect(
        find.text('Enviar para TODOS os 2 munícipes com telefone?'),
        findsOneWidget,
      );
    });

    testWidgets('voltar sai do modo de seleção antes de sair da tela', (
      t,
    ) async {
      final c = await _montar(t, _Falso([_m('1', 'Ana')]));
      c.read(selecaoMunicipesProvider.notifier).ligar();
      await t.pumpAndSettle();
      expect(find.byType(BarraSelecaoMunicipes), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(c.read(selecaoMunicipesProvider).ligado, isFalse);
      expect(find.byType(BarraSelecaoMunicipes), findsNothing);
      expect(find.byType(ConstituentsListPage), findsOneWidget);
    });
  });

  group('barra de seleção em celular, com o tema real do app', () {
    for (final largura in [360.0, 320.0]) {
      testWidgets('largura $largura: barra compacta e lista visível', (
        t,
      ) async {
        final ds = _Falso([_m('1', 'Ana'), _m('2', 'Beto'), _m('3', 'Caio')]);
        final c = await _montar(
          t,
          ds,
          tela: Size(largura, 740),
          temaReal: true,
        );
        c.read(selecaoMunicipesProvider.notifier).ligar();
        await t.pumpAndSettle();

        void confere() {
          final barra = find.byType(BarraSelecaoMunicipes);
          expect(barra, findsOneWidget);
          expect(t.getSize(barra).height, lessThanOrEqualTo(64));
          final cartao = find.text('Ana');
          expect(cartao, findsOneWidget);
          final topo = t.getTopLeft(cartao).dy;
          expect(topo, greaterThan(t.getBottomLeft(barra).dy));
          expect(topo, lessThan(740));
        }

        confere();
        expect(t.takeException(), isNull);

        for (final nome in ['Ana', 'Beto', 'Caio']) {
          await t.tap(find.text(nome));
        }
        await t.pumpAndSettle();
        expect(find.text('3 selecionado(s)'), findsOneWidget);
        expect(t.widget<IconButton>(_botaoEnviar).onPressed, isNotNull);
        confere();
        expect(t.takeException(), isNull);
      });
    }
  });
}
