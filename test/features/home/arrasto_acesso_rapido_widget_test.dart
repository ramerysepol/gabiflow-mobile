import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_selecao.dart';
import 'package:gabiflow_mobile/features/home/domain/arrasto_acesso_rapido.dart';
import 'package:gabiflow_mobile/features/home/domain/atalhos_modulos.dart';
import 'package:gabiflow_mobile/features/home/domain/dica_arrasto.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/acesso_rapido_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/arrasto_acesso_rapido_controller.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/legislativo_alertas_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/acesso_rapido.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/dica_arrasto.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/modulos_inicio.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/zona_remover.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chave = 'chave_teste';

/// Monta Acesso rapido + Modulos como no Inicio (rolagem + zona Remover).
Future<ProviderContainer> _monta(
  WidgetTester t,
  List<String> ids, {
  double altura = 900,
  Map<String, Object> extras = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    _chave: codificarIds(ids),
    ...extras,
  });
  t.view.physicalSize = Size(360, altura);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final rolagem = ScrollController();
  addTearDown(rolagem.dispose);
  final container = ProviderContainer(
    overrides: [
      chaveAcessoRapidoProvider.overrideWithValue(_chave),
      secoesAcessoRapidoProvider.overrideWithValue(
        secoesAcessoRapido(permissoesDoUsuario: const ['*'], features: null),
      ),
      secoesModulosProvider.overrideWithValue(
        secoesVisiveis(permissoesDoUsuario: const ['*'], features: null),
      ),
      legislativoNaoLidosProvider.overrideWith((ref) async => 0),
    ],
  );
  addTearDown(container.dispose);
  final ctrl = container.read(arrastoAcessoRapidoProvider)..rolagem = rolagem;
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: Stack(
            key: ctrl.viewportKey,
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: rolagem,
                  padding: const EdgeInsets.all(16),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [AcessoRapido(), DicaArrasto(), ModulosInicio()],
                  ),
                ),
              ),
              const ZonaRemover(),
            ],
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return container;
}

Finder _noAcesso(String titulo) =>
    find.descendant(of: find.byType(AcessoRapido), matching: find.text(titulo));
Finder _noModulo(String titulo) => find.descendant(
  of: find.byType(ModulosInicio),
  matching: find.text(titulo),
);

Future<TestGesture> _levanta(WidgetTester t, Offset ponto) async {
  final g = await t.startGesture(ponto);
  await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
  await g.moveBy(const Offset(0, -12));
  await t.pump();
  return g;
}

Future<void> _leva(WidgetTester t, TestGesture g, Offset destino) async {
  await g.moveTo(destino);
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _solta(WidgetTester t, TestGesture g) async {
  await g.up();
  await t.pumpAndSettle();
}

Future<String?> _salvo() async =>
    (await SharedPreferences.getInstance()).getString(_chave);

void main() {
  testWidgets('arrastar modulo para o Acesso rapido entra na posicao e salva', (
    t,
  ) async {
    final c = await _monta(t, ['agenda', 'atendimento']);
    final origem = t.getCenter(_noModulo('Colaboradores'));
    final destino = t.getCenter(_noAcesso('Agenda')) - const Offset(40, 0);

    final g = await _levanta(t, origem);
    expect(c.read(arrastoAcessoRapidoProvider).ativo, isTrue);
    await _leva(t, g, destino);
    expect(c.read(arrastoAcessoRapidoProvider).alvo, const AlvoLacuna(0));
    await _solta(t, g);

    final esperado = ['colaboradores', 'agenda', 'atendimento'];
    expect(c.read(acessoRapidoProvider).ids, esperado);
    expect(await _salvo(), codificarIds(esperado));
    expect(c.read(arrastoAcessoRapidoProvider).ativo, isFalse);
    // O modulo continua no menu (o lugar de origem permanece).
    expect(_noModulo('Colaboradores'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('reordenar dentro do Acesso rapido troca a posicao e salva', (
    t,
  ) async {
    final c = await _monta(t, ['agenda', 'atendimento', 'eleitoral']);
    final g = await _levanta(t, t.getCenter(_noAcesso('Agenda')));
    await _leva(t, g, t.getCenter(_noAcesso('Dados Eleitorais')));
    expect(c.read(arrastoAcessoRapidoProvider).alvo, const AlvoLacuna(2));
    await _solta(t, g);

    final esperado = ['atendimento', 'eleitoral', 'agenda'];
    expect(c.read(acessoRapidoProvider).ids, esperado);
    expect(await _salvo(), codificarIds(esperado));
    expect(t.takeException(), isNull);
  });

  testWidgets('arrastar para a zona Remover tira o atalho', (t) async {
    final c = await _monta(t, ['agenda', 'atendimento']);
    final g = await _levanta(t, t.getCenter(_noAcesso('Agenda')));
    expect(find.text('Remover'), findsOneWidget);
    await _leva(t, g, const Offset(180, 860));
    expect(c.read(arrastoAcessoRapidoProvider).alvo, const AlvoRemover());
    await _solta(t, g);
    expect(c.read(acessoRapidoProvider).ids, ['atendimento']);
    expect(find.text('Remover'), findsNothing);
  });

  testWidgets('lista cheia: soltar sobre atalho substitui', (t) async {
    final ids = [
      'agenda',
      'atendimento',
      'eleitoral',
      'municipes',
      'demandas',
      'documentos',
    ];
    final c = await _monta(t, ids);
    final g = await _levanta(t, t.getCenter(_noModulo('Colaboradores')));
    await _leva(t, g, t.getCenter(_noAcesso('Atendimento')));
    expect(c.read(arrastoAcessoRapidoProvider).alvo, const AlvoSubstituir(1));
    expect(find.text('Substituir'), findsOneWidget);
    await _solta(t, g);
    expect(c.read(acessoRapidoProvider).ids, [
      'agenda',
      'colaboradores',
      'eleitoral',
      'municipes',
      'demandas',
      'documentos',
    ]);
  });

  testWidgets('soltar fora de qualquer alvo cancela sem alterar', (t) async {
    final c = await _monta(t, ['agenda', 'atendimento']);
    final g = await _levanta(t, t.getCenter(_noModulo('Colaboradores')));
    await _leva(t, g, const Offset(180, 600));
    expect(c.read(arrastoAcessoRapidoProvider).alvo, isNull);
    await _solta(t, g);
    expect(c.read(acessoRapidoProvider).ids, ['agenda', 'atendimento']);
  });

  testWidgets('app indo para segundo plano cancela o arrasto', (t) async {
    final c = await _monta(t, ['agenda', 'atendimento']);
    final g = await _levanta(t, t.getCenter(_noModulo('Colaboradores')));
    await _leva(t, g, t.getCenter(_noAcesso('Agenda')));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(c.read(arrastoAcessoRapidoProvider).ativo, isFalse);
    await _solta(t, g);
    expect(c.read(acessoRapidoProvider).ids, ['agenda', 'atendimento']);
    expect(await _salvo(), codificarIds(['agenda', 'atendimento']));
  });

  testWidgets('estado inactive passageiro NAO cancela o arrasto', (t) async {
    final c = await _monta(t, ['agenda', 'atendimento']);
    final g = await _levanta(t, t.getCenter(_noModulo('Colaboradores')));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(c.read(arrastoAcessoRapidoProvider).ativo, isTrue);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _solta(t, g);
  });

  testWidgets('dica aparece nas primeiras vezes', (t) async {
    await _monta(t, ['agenda']);
    expect(find.text(textoDicaArrasto), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getInt(chaveDicaArrasto(_chave)), 1);
  });

  testWidgets('dica some depois que o usuario ja arrastou', (t) async {
    await _monta(t, ['agenda'], extras: {chaveDicaArrasto(_chave): dicaUsada});
    expect(find.text(textoDicaArrasto), findsNothing);
  });
}
