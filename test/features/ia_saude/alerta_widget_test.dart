import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gabiflow_mobile/core/auth/permissoes.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/arrasto_acesso_rapido_controller.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/acesso_rapido.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/modulos_inicio.dart';
import 'package:gabiflow_mobile/features/ia_saude/data/ia_saude_repositorio.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/alerta_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/situacao_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/providers/saude_ia_provider.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/widgets/detalhes_saude_sheet.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/widgets/faixa_saude_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/widgets/indicador_saude_ia.dart';

import '../home/apoio/inicio_real.dart';
import 'apoio/repo_falso.dart';

SaudeIa _completa(List<AlertaIa> a) => SaudeIa(
  alertas: a,
  pior: a.isEmpty ? SituacaoIa.ok : a.first.situacao,
  completa: true,
);

Override _saude(RepoFalso repo) => saudeIaProvider.overrideWith(
  (ref) => SaudeIaNotifier(repo, logado: true, observarCiclo: false),
);

final _faixa = find.byKey(const ValueKey('faixa_saude_ia'));
final _indicador = find.byKey(const ValueKey('indicador_saude_ia'));

/// Desmonta a árvore e descarta o container ANTES do fim do teste, para
/// cancelar os temporizadores do notifier (o teste exige zero pendentes).
Future<void> _encerrar(WidgetTester t, ProviderContainer c) async {
  await t.pumpWidget(const SizedBox());
  c.dispose();
}

/// Distância entre o Acesso rápido e os Módulos (não depende da rolagem).
double _distancia(WidgetTester t) =>
    t.getTopLeft(find.byType(ModulosInicio)).dy -
    t.getTopLeft(find.byType(AcessoRapido)).dy;

void main() {
  testWidgets('Início sem alerta: nada de faixa nem indicador', (t) async {
    final c = await montarInicioReal(
      t,
      ['agenda'],
      extras: [_saude(RepoFalso(saudeInicial: _completa([])))],
    );
    expect(_faixa, findsNothing);
    expect(_indicador, findsNothing);
    expect(find.byType(AcessoRapido), findsOneWidget);
    await _encerrar(t, c);
  });

  testWidgets(
    'Início com alerta: faixa acima do Acesso rápido; adiar deixa só o indicador',
    (t) async {
      final repo = RepoFalso(saudeInicial: _completa([alertaTeste()]));
      final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);

      expect(_faixa, findsOneWidget);
      expect(_indicador, findsOneWidget);
      expect(find.text('IA sem créditos'), findsOneWidget);
      expect(
        find.text('Bot do WhatsApp (OpenAI) · desde 04/11'),
        findsOneWidget,
      );
      expect(
        t.getTopLeft(_faixa).dy,
        lessThan(t.getTopLeft(find.byType(AcessoRapido)).dy),
      );

      await t.tap(_faixa);
      await t.pumpAndSettle();
      expect(find.text('Problemas com a IA'), findsOneWidget);
      expect(find.text('Mensagem do servidor'), findsOneWidget);
      expect(find.text('Afeta: bot, resumo'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('botao_lembrar_depois')));
      await t.pumpAndSettle();
      expect(_faixa, findsNothing);
      expect(_indicador, findsOneWidget, reason: 'indicador não some');

      // o indicador abre a mesma folha
      await t.tap(_indicador);
      await t.pumpAndSettle();
      expect(find.text('Problemas com a IA'), findsOneWidget);
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      await _encerrar(t, c);
    },
  );

  Future<TestGesture> iniciarArrasto(
    WidgetTester t,
    ProviderContainer c,
  ) async {
    final alvo = find.descendant(
      of: find.byType(ModulosInicio),
      matching: find.text('Colaboradores'),
    );
    final g = await t.startGesture(t.getCenter(alvo));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, -12));
    await t.pump();
    expect(c.read(arrastoAcessoRapidoProvider).ativo, isTrue);
    return g;
  }

  testWidgets(
    'arrasto: alerta que chega no meio do arrasto só aparece ao soltar',
    (t) async {
      final repo = RepoFalso(saudeInicial: _completa([]));
      final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);
      expect(_faixa, findsNothing);
      final g = await iniciarArrasto(t, c);
      await t.pump(const Duration(milliseconds: 300));
      final topoAntes = _distancia(t);

      repo.saudeInicial = _completa([alertaTeste()]);
      await c.read(saudeIaProvider.notifier).atualizar();
      await t.pump();
      expect(_faixa, findsNothing, reason: 'não aparece durante o arrasto');
      expect(_distancia(t), topoAntes);

      await g.up();
      await t.pumpAndSettle();
      expect(c.read(arrastoAcessoRapidoProvider).ativo, isFalse);
      expect(_faixa, findsOneWidget);
      await _encerrar(t, c);
    },
  );

  testWidgets('arrasto: alerta que some no meio do arrasto só sai ao soltar', (
    t,
  ) async {
    final repo = RepoFalso(saudeInicial: _completa([alertaTeste()]));
    final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);
    expect(_faixa, findsOneWidget);
    final g = await iniciarArrasto(t, c);
    await t.pump(const Duration(milliseconds: 300));
    final topoAntes = _distancia(t);

    repo.saudeInicial = _completa([]);
    await c.read(saudeIaProvider.notifier).atualizar();
    await t.pump(const Duration(milliseconds: 300));
    expect(_faixa, findsOneWidget, reason: 'continua durante o arrasto');
    expect(find.text('IA sem créditos'), findsOneWidget);
    expect(_distancia(t), topoAntes);

    await g.up();
    await t.pumpAndSettle();
    expect(_faixa, findsNothing);
    await _encerrar(t, c);
  });

  testWidgets('quem recebe só pior: aviso simples, sem ações', (t) async {
    final repo = RepoFalso(
      saudeInicial: const SaudeIa(pior: SituacaoIa.semCreditos),
    );
    final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);
    expect(
      find.text('A IA do gabinete está indisponível. Avise o administrador.'),
      findsOneWidget,
    );
    await t.tap(_faixa);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('botao_lembrar_depois')), findsNothing);
    expect(find.byKey(const ValueKey('botao_testar_ia')), findsNothing);
    await _encerrar(t, c);
  });

  testWidgets('só pior e creditos_baixos: nada aparece', (t) async {
    final repo = RepoFalso(
      saudeInicial: const SaudeIa(pior: SituacaoIa.creditosBaixos),
    );
    final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);
    expect(_faixa, findsNothing);
    expect(_indicador, findsNothing);
    await _encerrar(t, c);
  });

  testWidgets('falha na consulta: nada aparece, sem erro', (t) async {
    final repo = RepoFalso(falhaSaude: true);
    final c = await montarInicioReal(t, ['agenda'], extras: [_saude(repo)]);
    expect(_faixa, findsNothing);
    expect(_indicador, findsNothing);
    await _encerrar(t, c);
  });

  Future<ProviderContainer> montarFolha(
    WidgetTester t,
    RepoFalso repo,
    List<String> permissoes,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (c, s) => Scaffold(
            body: Column(
              children: [
                const FaixaSaudeIa(),
                Builder(
                  builder: (c) => TextButton(
                    onPressed: () => abrirDetalhesSaudeIa(c),
                    child: const Text('abrir'),
                  ),
                ),
                const IndicadorSaudeIa(),
              ],
            ),
          ),
        ),
        GoRoute(
          path: rotaIaConfiguracoes,
          builder: (c, s) => const Text('TELA IA'),
        ),
        GoRoute(
          path: rotaBotWhatsapp,
          builder: (c, s) => const Text('TELA BOT'),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        _saude(repo),
        iaSaudeRepositorioProvider.overrideWithValue(repo),
        permissoesProvider.overrideWithValue(permissoes),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    return container;
  }

  testWidgets('Configurar: bot vai para o Bot; sem permissão não aparece', (
    t,
  ) async {
    final repo = RepoFalso(
      saudeInicial: _completa([
        alertaTeste(),
        alertaTeste(origem: 'hub', situacao: SituacaoIa.creditosBaixos),
      ]),
    );
    final c = await montarFolha(t, repo, const ['settings:whatsapp_bot']);
    expect(find.byKey(const ValueKey('configurar_bot:openai')), findsOneWidget);
    expect(find.byKey(const ValueKey('configurar_hub:openai')), findsNothing);
    await t.tap(find.byKey(const ValueKey('configurar_bot:openai')));
    await t.pumpAndSettle();
    expect(find.text('TELA BOT'), findsOneWidget);
    await _encerrar(t, c);
  });

  testWidgets('Configurar: hub vai para a tela de IA (admin)', (t) async {
    final repo = RepoFalso(
      saudeInicial: _completa([alertaTeste(origem: 'hub')]),
    );
    final c = await montarFolha(t, repo, const ['*']);
    await t.tap(find.byKey(const ValueKey('configurar_hub:openai')));
    await t.pumpAndSettle();
    expect(find.text('TELA IA'), findsOneWidget);
    await _encerrar(t, c);
  });

  testWidgets('Testar agora: 429 mostra "Aguarde N s"', (t) async {
    final repo = RepoFalso(
      saudeInicial: _completa([alertaTeste()]),
      falhaDiagnostico: IaSaudeErro('x', status: 429, retryAfter: '42'),
    );
    final c = await montarFolha(t, repo, const ['*']);
    await t.tap(find.byKey(const ValueKey('botao_testar_ia')));
    await t.pumpAndSettle();
    expect(find.text('Aguarde 42 s para testar de novo.'), findsOneWidget);
    expect(repo.diagnosticos, 1);
    await _encerrar(t, c);
  });

  testWidgets('Testar agora: sucesso reconsulta a saúde', (t) async {
    final repo = RepoFalso(saudeInicial: _completa([alertaTeste()]));
    final c = await montarFolha(t, repo, const ['*']);
    final antes = repo.consultasSaude;
    await t.tap(find.byKey(const ValueKey('botao_testar_ia')));
    await t.pumpAndSettle();
    expect(find.textContaining('Teste concluído'), findsOneWidget);
    expect(repo.consultasSaude, greaterThan(antes));
    await _encerrar(t, c);
  });

  testWidgets('sem permissão de testar: botão não existe', (t) async {
    final repo = RepoFalso(saudeInicial: _completa([alertaTeste()]));
    final c = await montarFolha(t, repo, const ['people:list']);
    expect(find.byKey(const ValueKey('botao_testar_ia')), findsNothing);
    expect(find.byKey(const ValueKey('botao_lembrar_depois')), findsOneWidget);
    await _encerrar(t, c);
  });
}
