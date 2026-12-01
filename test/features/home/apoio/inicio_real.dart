import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gabiflow_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:gabiflow_mobile/features/dashboard/data/models/dashboard_stats_model.dart';
import 'package:gabiflow_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:gabiflow_mobile/features/dashboard/presentation/providers/painel_provider.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_selecao.dart';
import 'package:gabiflow_mobile/features/home/domain/atalhos_modulos.dart';
import 'package:gabiflow_mobile/features/home/presentation/pages/dashboard_page.dart';
import 'package:gabiflow_mobile/features/home/presentation/pages/home_page.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/acesso_rapido_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/legislativo_alertas_provider.dart';
import 'package:gabiflow_mobile/core/auth/permissoes.dart';
import 'package:shared_preferences/shared_preferences.dart';

const chaveInicioReal = 'chave_teste';

class _AuthFalso extends StateNotifier<AuthState> implements AuthNotifier {
  _AuthFalso() : super(const AuthState());
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// Executa [corpo] capturando os erros do framework (FlutterError.onError) e
/// restaura o tratador ao fim, antes da checagem do binding de teste.
Future<List<FlutterErrorDetails>> capturandoErros(
  Future<void> Function() corpo,
) async {
  final erros = <FlutterErrorDetails>[];
  final antigo = FlutterError.onError;
  FlutterError.onError = erros.add;
  try {
    await corpo();
  } finally {
    FlutterError.onError = antigo;
  }
  return erros;
}

/// Monta a arvore REAL: GoRouter > HomePage (Scaffold + ClipRRect + Container)
/// > DashboardPage, sem Scaffold/Material extra.
Future<ProviderContainer> montarInicioReal(
  WidgetTester t,
  List<String> ids, {
  double largura = 360,
  double altura = 800,
  List<Override> extras = const [],
  List<RouteBase> rotasExtras = const [],
  ThemeData? tema,
  void Function(GoRouter)? aoCriarRouter,
}) async {
  SharedPreferences.setMockInitialValues({chaveInicioReal: codificarIds(ids)});
  t.view.physicalSize = Size(largura, altura);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith((ref) => _AuthFalso()),
      permissoesProvider.overrideWithValue(const ['*']),
      chaveAcessoRapidoProvider.overrideWithValue(chaveInicioReal),
      secoesAcessoRapidoProvider.overrideWithValue(
        secoesAcessoRapido(permissoesDoUsuario: const ['*'], features: null),
      ),
      secoesModulosProvider.overrideWithValue(
        secoesVisiveis(permissoesDoUsuario: const ['*'], features: null),
      ),
      legislativoNaoLidosProvider.overrideWith((ref) async => 0),
      dashboardStatsProvider.overrideWith(
        (ref) async => const DashboardStatsModel(
          totalConstituents: 0,
          newConstituentsToday: 0,
          totalDemands: 0,
          openDemands: 0,
          resolvedDemandsToday: 0,
          upcomingEvents: 0,
          eventsThisWeek: 0,
          messagestoday: 0,
          messagesSent: 0,
        ),
      ),
      painelProvider.overrideWith((ref) async => throw Exception('sem rede')),
      ...extras,
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      ShellRoute(
        builder: (c, s, child) => HomePage(child: child),
        routes: [
          GoRoute(path: '/home', builder: (c, s) => const DashboardPage()),
          ...rotasExtras,
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  aoCriarRouter?.call(router);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router, theme: tema),
    ),
  );
  await t.pumpAndSettle();
  return container;
}
