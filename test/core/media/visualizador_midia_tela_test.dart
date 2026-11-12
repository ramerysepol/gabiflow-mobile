import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/media/salvar_midia_service.dart';
import 'package:gabiflow_mobile/core/media/visualizador_midia_tela.dart';

class _ServicoFalso extends SalvarMidiaService {
  _ServicoFalso({this.erro, this.espera});
  final Object? erro;
  final Completer<void>? espera;
  int chamadasSalvar = 0;
  int chamadasCompartilhar = 0;

  @override
  Future<ResultadoSalvar> salvarUrl(
    String url, {
    String? nome,
    String? mime,
    void Function(int, int)? onProgress,
  }) async {
    chamadasSalvar++;
    await espera?.future;
    if (erro != null) throw erro!;
    return const ResultadoSalvar(mensagem: 'Salvo na galeria', naGaleria: true);
  }

  @override
  Future<void> compartilharUrl(String url, {String? nome, String? mime}) async {
    chamadasCompartilhar++;
    await espera?.future;
  }
}

Future<void> _abrir(WidgetTester t, _ServicoFalso servico) async {
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => VisualizadorMidiaTela(
                  titulo: 'Imagem',
                  url: 'https://x/a.jpg',
                  mime: 'image/*',
                  servico: servico,
                  midia: const SizedBox(
                    key: Key('midia'),
                    width: 50,
                    height: 50,
                  ),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('abre com barras e botões rotulados', (t) async {
    await _abrir(t, _ServicoFalso());
    expect(find.text('Imagem'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
    expect(find.text('Baixar'), findsOneWidget);
    expect(find.text('Compartilhar'), findsOneWidget);
    expect(find.byKey(const Key('midia')), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('Baixar com toque duplo chama o serviço uma vez e avisa', (
    t,
  ) async {
    final espera = Completer<void>();
    final s = _ServicoFalso(espera: espera);
    await _abrir(t, s);
    await t.tap(find.text('Baixar'));
    await t.pump();
    expect(find.text('Baixando…'), findsOneWidget);
    await t.tap(find.text('Baixando…'), warnIfMissed: false);
    await t.pump();
    espera.complete();
    await t.pumpAndSettle();
    expect(s.chamadasSalvar, 1);
    expect(find.text('Salvo na galeria'), findsOneWidget);
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.text('Baixar'), findsOneWidget);
  });

  testWidgets('sem permissão mostra mensagem e atalho', (t) async {
    await _abrir(t, _ServicoFalso(erro: const SemPermissaoGaleria()));
    await t.tap(find.text('Baixar'));
    await t.pumpAndSettle();
    expect(find.text('Sem permissão para salvar na galeria.'), findsOneWidget);
    expect(find.text('Configurações'), findsOneWidget);
  });

  testWidgets('erro genérico mostra mensagem amigável', (t) async {
    await _abrir(t, _ServicoFalso(erro: Exception('boom')));
    await t.tap(find.text('Baixar'));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
  });

  testWidgets('Compartilhar mostra andamento e chama uma vez', (t) async {
    final espera = Completer<void>();
    final s = _ServicoFalso(espera: espera);
    await _abrir(t, s);
    await t.tap(find.text('Compartilhar'));
    await t.pump();
    expect(find.text('Preparando…'), findsOneWidget);
    espera.complete();
    await t.pumpAndSettle();
    expect(s.chamadasCompartilhar, 1);
    expect(find.text('Compartilhar'), findsOneWidget);
  });

  testWidgets('voltar fecha só o visualizador', (t) async {
    await _abrir(t, _ServicoFalso());
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
    expect(find.text('Baixar'), findsNothing);
  });
}
