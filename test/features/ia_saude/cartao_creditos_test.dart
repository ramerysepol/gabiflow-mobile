import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ia_saude/data/ia_saude_repositorio.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/saldo_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/situacao_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/providers/saude_ia_provider.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/widgets/cartao_creditos_ia.dart';

import 'apoio/repo_falso.dart';

ChaveSaldoIa _chave({
  String origem = 'hub',
  bool editavel = true,
  double? saldo,
  double? limite,
  SituacaoIa situacao = SituacaoIa.ok,
}) => ChaveSaldoIa(
  origem: origem,
  provedor: 'openai',
  rotulo: origem == 'bot'
      ? 'Bot do WhatsApp (OpenAI)'
      : 'Inteligência Artificial (OpenAI)',
  editavel: editavel,
  situacao: situacao,
  saldoInformadoUsd: saldo,
  saldoInformadoEm: saldo == null ? null : DateTime(2026, 11, 10),
  alertaAbaixoDeUsd: limite,
  limiteEfetivoUsd: saldo == null ? null : (limite ?? saldo * 0.2),
  gastoEstimadoUsd: saldo == null ? null : saldo * 0.75,
  restanteEstimadoUsd: saldo == null ? null : saldo * 0.25,
);

Future<void> _montar(
  WidgetTester t,
  RepoFalso repo, {
  String origem = 'hub',
}) async {
  final c = ProviderContainer(
    overrides: [
      iaSaudeRepositorioProvider.overrideWithValue(repo),
      saudeIaProvider.overrideWith(
        (ref) => SaudeIaNotifier(repo, logado: false, observarCiclo: false),
      ),
    ],
  );
  addTearDown(c.dispose);
  t.view.physicalSize = const Size(400, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: CartaoCreditosIa(origem: origem)),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sem saldo informado: avisa e mostra o formulário', (t) async {
    await _montar(t, RepoFalso(saldosIniciais: [_chave()]));
    expect(find.text('Créditos da IA'), findsOneWidget);
    expect(find.byKey(const ValueKey('sem_acompanhamento')), findsOneWidget);
    expect(find.text('Saldo atual no provedor (US\$)'), findsOneWidget);
    expect(find.text('Avisar quando ficar abaixo de (US\$)'), findsOneWidget);
    expect(find.byKey(const ValueKey('parar_acompanhar')), findsNothing);
    expect(find.textContaining('ESTIMADO'), findsOneWidget);
  });

  testWidgets('com saldo: mostra números, barra e limite automático', (
    t,
  ) async {
    await _montar(t, RepoFalso(saldosIniciais: [_chave(saldo: 20)]));
    expect(find.text('Saldo informado: US\$ 20,00 em 10/11'), findsOneWidget);
    expect(find.text('Gasto estimado: US\$ 15,00'), findsOneWidget);
    expect(find.text('Restante estimado: US\$ 5,00'), findsOneWidget);
    expect(
      find.text('Aviso abaixo de: US\$ 4,00 (automático)'),
      findsOneWidget,
    );
    final barra = t.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('barra_restante')),
    );
    expect(barra.value, closeTo(0.25, 1e-9));
    expect(find.byKey(const ValueKey('parar_acompanhar')), findsOneWidget);
  });

  testWidgets('filtra por origem', (t) async {
    final repo = RepoFalso(
      saldosIniciais: [
        _chave(),
        _chave(origem: 'bot'),
      ],
    );
    await _montar(t, repo, origem: 'bot');
    expect(find.text('Bot do WhatsApp (OpenAI)'), findsOneWidget);
    expect(find.text('Inteligência Artificial (OpenAI)'), findsNothing);
  });

  testWidgets('chave do GabiFlow: sem formulário', (t) async {
    await _montar(t, RepoFalso(saldosIniciais: [_chave(editavel: false)]));
    expect(find.byKey(const ValueKey('chave_gabiflow')), findsOneWidget);
    expect(find.byKey(const ValueKey('campo_saldo')), findsNothing);
    expect(find.byKey(const ValueKey('salvar_creditos')), findsNothing);
  });

  testWidgets('salvar aceita vírgula e envia número', (t) async {
    final repo = RepoFalso(saldosIniciais: [_chave()]);
    await _montar(t, repo);
    await t.enterText(find.byKey(const ValueKey('campo_saldo')), '12,5');
    await t.enterText(find.byKey(const ValueKey('campo_limite')), '2.5');
    await t.tap(find.byKey(const ValueKey('salvar_creditos')));
    await t.pumpAndSettle();
    expect(repo.salvos, [
      {'origem': 'hub', 'provedor': 'openai', 'saldo': 12.5, 'limite': 2.5},
    ]);
    expect(find.byKey(const ValueKey('ok_creditos')), findsOneWidget);
  });

  testWidgets('validação local: não chama o servidor', (t) async {
    final repo = RepoFalso(saldosIniciais: [_chave()]);
    await _montar(t, repo);
    await t.tap(find.byKey(const ValueKey('salvar_creditos')));
    await t.pumpAndSettle();
    expect(repo.salvos, isEmpty);
    expect(find.byKey(const ValueKey('erro_creditos')), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('campo_saldo')), '5');
    await t.enterText(find.byKey(const ValueKey('campo_limite')), '9');
    await t.tap(find.byKey(const ValueKey('salvar_creditos')));
    await t.pumpAndSettle();
    expect(repo.salvos, isEmpty);
    expect(find.textContaining('maior que o saldo'), findsOneWidget);
  });

  testWidgets('erro do servidor (409) aparece na tela', (t) async {
    final repo = RepoFalso(
      saldosIniciais: [_chave()],
      falhaSalvar: IaSaudeErro('Chave do GabiFlow.', status: 409),
    );
    await _montar(t, repo);
    await t.enterText(find.byKey(const ValueKey('campo_saldo')), '10');
    await t.tap(find.byKey(const ValueKey('salvar_creditos')));
    await t.pumpAndSettle();
    expect(find.text('Chave do GabiFlow.'), findsOneWidget);
  });

  testWidgets('parar de acompanhar envia saldo nulo', (t) async {
    final repo = RepoFalso(saldosIniciais: [_chave(saldo: 20)]);
    await _montar(t, repo);
    await t.ensureVisible(find.byKey(const ValueKey('parar_acompanhar')));
    await t.tap(find.byKey(const ValueKey('parar_acompanhar')));
    await t.pumpAndSettle();
    expect(repo.salvos.single['saldo'], isNull);
  });

  testWidgets('rota ausente (404): indisponível, sem quebrar', (t) async {
    await _montar(t, RepoFalso(falhaSaldos: IaSaudeErro('x', status: 404)));
    expect(
      find.text('Acompanhamento de créditos indisponível no momento'),
      findsOneWidget,
    );
  });

  testWidgets('sem permissão (403): cartão não aparece', (t) async {
    await _montar(t, RepoFalso(falhaSaldos: IaSaudeErro('x', status: 403)));
    expect(find.text('Créditos da IA'), findsNothing);
    expect(find.textContaining('indisponível'), findsNothing);
  });
}
