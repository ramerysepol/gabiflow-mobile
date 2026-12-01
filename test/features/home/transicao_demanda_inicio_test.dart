import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gabiflow_mobile/core/theme/app_theme.dart';
import 'package:gabiflow_mobile/features/dashboard/domain/painel_modelos.dart';
import 'package:gabiflow_mobile/features/dashboard/presentation/providers/painel_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/pages/dashboard_page.dart';
import 'package:gabiflow_mobile/features/home/presentation/pages/home_page.dart';

import 'apoio/inicio_real.dart';

/// Regressao: tocar numa demanda do painel do Inicio e avancar a transicao
/// quadro a quadro nao pode lancar "No Material widget found" nem o aviso do
/// ListTile dentro de DecoratedBox com fundo.
void main() {
  testWidgets('abrir demanda a partir do painel do Inicio nao quebra', (
    t,
  ) async {
    final h = t.ensureSemantics();
    late GoRouter router;
    final erros = await capturandoErros(() async {
      final container = await montarInicioReal(
        t,
        const ['agenda'],
        extras: [
          painelProvider.overrideWith(
            (ref) async => PainelDashboard(
              widgets: const PainelWidgets(demands: true),
              demandasRecentes: [
                PainelDemanda(
                  id: 7,
                  titulo: 'Buraco na rua',
                  status: 'pending',
                  data: DateTime(2026, 11, 1),
                ),
              ],
            ),
          ),
        ],
        tema: AppTheme.light(),
        rotasExtras: [
          GoRoute(
            path: '/home/demands/:id',
            builder: (c, s) => Scaffold(
              appBar: AppBar(title: const Text('Detalhe')),
              body: Text('Demanda ${s.pathParameters['id']}'),
            ),
          ),
        ],
        aoCriarRouter: (r) => router = r,
      );
      await t.scrollUntilVisible(
        find.text('Buraco na rua'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pump();
      await t.tap(find.text('Buraco na rua'));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
      }
      await t.pumpAndSettle();
      expect(find.text('Demanda 7'), findsOneWidget);
      expect(container, isNotNull);

      // volta: a transicao de saida tambem nao pode quebrar
      router.pop();
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
      }
      await t.pumpAndSettle();
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
    });
    expect([
      for (final e in erros) e.exceptionAsString().split('\n').first,
    ], isEmpty);
    h.dispose();
  });
}
