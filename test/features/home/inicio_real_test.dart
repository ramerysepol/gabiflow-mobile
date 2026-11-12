import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_selecao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/acesso_rapido_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/arrasto_acesso_rapido_controller.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/acesso_rapido.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/modulos_inicio.dart';

import 'apoio/inicio_real.dart';

Finder _noAcesso(String s) =>
    find.descendant(of: find.byType(AcessoRapido), matching: find.text(s));
Finder _noModulo(String s) =>
    find.descendant(of: find.byType(ModulosInicio), matching: find.text(s));

List<String> _resumo(List<FlutterErrorDetails> e) => [
  for (final x in e) x.exceptionAsString().split('\n').first,
];

void main() {
  testWidgets('real: arrastar modulo para o Acesso rapido', (t) async {
    final h = t.ensureSemantics();
    late ProviderContainer c;
    final erros = await capturandoErros(() async {
      c = await montarInicioReal(t, ['agenda', 'atendimento']);
      final g = await t.startGesture(t.getCenter(_noModulo('Colaboradores')));
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -12));
      await t.pump();
      expect(c.read(arrastoAcessoRapidoProvider).ativo, isTrue);
      final destino = t.getCenter(_noAcesso('Agenda')) - const Offset(40, 0);
      await g.moveTo(destino);
      await t.pump(const Duration(milliseconds: 50));
      await g.up();
      await t.pumpAndSettle();
      expect(c.read(acessoRapidoProvider).ids, [
        'colaboradores',
        'agenda',
        'atendimento',
      ]);
    });
    expect(_resumo(erros), isEmpty);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('real: reordenar dentro do Acesso rapido', (t) async {
    final h = t.ensureSemantics();
    late ProviderContainer c;
    final erros = await capturandoErros(() async {
      c = await montarInicioReal(t, ['agenda', 'atendimento', 'eleitoral']);
      final g = await t.startGesture(t.getCenter(_noAcesso('Agenda')));
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -12));
      await t.pump();
      expect(c.read(arrastoAcessoRapidoProvider).ativo, isTrue);
      await g.moveTo(t.getCenter(_noAcesso('Dados Eleitorais')));
      await t.pump(const Duration(milliseconds: 50));
      await g.up();
      await t.pumpAndSettle();
      expect(c.read(acessoRapidoProvider).ids, [
        'atendimento',
        'eleitoral',
        'agenda',
      ]);
    });
    expect(_resumo(erros), isEmpty);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('real: arrastar para Remover', (t) async {
    final h = t.ensureSemantics();
    late ProviderContainer c;
    final erros = await capturandoErros(() async {
      c = await montarInicioReal(t, ['agenda', 'atendimento']);
      final g = await t.startGesture(t.getCenter(_noAcesso('Agenda')));
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -12));
      await t.pump();
      final zona = t.getCenter(find.text('Remover'));
      await g.moveTo(zona);
      await t.pump(const Duration(milliseconds: 50));
      await g.up();
      await t.pumpAndSettle();
      expect(c.read(acessoRapidoProvider).ids, ['atendimento']);
    });
    expect(_resumo(erros), isEmpty);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('real: grade com 2 linhas, modulo entra na frente', (t) async {
    final h = t.ensureSemantics();
    late ProviderContainer c;
    final erros = await capturandoErros(() async {
      c = await montarInicioReal(t, [
        'agenda',
        'atendimento',
        'eleitoral',
        'municipes',
        'demandas',
      ]);
      final g = await t.startGesture(t.getCenter(_noModulo('Colaboradores')));
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -12));
      await t.pump();
      for (final alvo in ['Agenda', 'Demandas', 'Atendimento', 'Agenda']) {
        await g.moveTo(t.getCenter(_noAcesso(alvo)) - const Offset(30, 0));
        await t.pump(const Duration(milliseconds: 50));
      }
      await g.up();
      await t.pumpAndSettle();
      expect(c.read(acessoRapidoProvider).ids!.first, 'colaboradores');
    });
    expect(_resumo(erros), isEmpty);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('real: reordenar entre linhas', (t) async {
    final h = t.ensureSemantics();
    late ProviderContainer c;
    final erros = await capturandoErros(() async {
      c = await montarInicioReal(t, [
        'agenda',
        'atendimento',
        'eleitoral',
        'municipes',
        'demandas',
      ]);
      final g = await t.startGesture(t.getCenter(_noAcesso('Agenda')));
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -12));
      await t.pump();
      for (final alvo in ['Munícipes', 'Demandas']) {
        await g.moveTo(t.getCenter(_noAcesso(alvo)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await g.up();
      await t.pumpAndSettle();
      expect(c.read(acessoRapidoProvider).ids!.last, 'agenda');
    });
    expect(_resumo(erros), isEmpty);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  group('folha do lapis (arvore real, semantica ligada)', () {
    Future<void> abrir(WidgetTester t) async {
      await t.tap(find.byTooltip('Personalizar acesso rápido'));
      await t.pumpAndSettle();
    }

    testWidgets('"-" e "+" aplicam na hora e a grade reflete', (t) async {
      final h = t.ensureSemantics();
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento']);
        await abrir(t);
        await t.tap(find.byTooltip('Remover Agenda'));
        await t.pumpAndSettle();
        expect(c.read(acessoRapidoProvider).ids, ['atendimento']);
        expect(_noAcesso('Agenda'), findsNothing);
        final adicionar = find
            .byWidgetPredicate(
              (w) =>
                  w is IconButton && (w.tooltip ?? '').startsWith('Adicionar'),
            )
            .first;
        await t.tap(adicionar);
        await t.pumpAndSettle();
        final ids = c.read(acessoRapidoProvider).ids!;
        expect(ids.length, 2);
        expect(ids.first, 'atendimento');
        final salvo = (await SharedPreferences.getInstance()).getString(
          chaveInicioReal,
        );
        expect(salvo, codificarIds(ids));
      });
      expect(_resumo(erros), isEmpty);
      h.dispose();
    });

    testWidgets('reordenar na folha salva ao soltar, sem excecao', (t) async {
      final h = t.ensureSemantics();
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento']);
        await abrir(t);
        final alca = find.byIcon(Icons.drag_handle_rounded).first;
        final g = await t.startGesture(t.getCenter(alca));
        await t.pump(const Duration(milliseconds: 100));
        for (var i = 0; i < 8; i++) {
          await g.moveBy(const Offset(0, 14));
          await t.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await t.pumpAndSettle();
        expect(c.read(acessoRapidoProvider).ids, ['atendimento', 'agenda']);
      });
      expect(_resumo(erros), isEmpty);
      h.dispose();
    });

    testWidgets('limite de 6 respeitado pelo "+"', (t) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, [
          'agenda',
          'atendimento',
          'eleitoral',
          'municipes',
          'demandas',
          'documentos',
        ]);
        await abrir(t);
        await t.drag(find.byType(CustomScrollView).last, const Offset(0, -450));
        await t.pumpAndSettle();
        final botoes = find.byWidgetPredicate(
          (w) => w is IconButton && (w.tooltip ?? '').startsWith('Adicionar'),
        );
        expect(botoes, findsWidgets);
        for (final b in t.widgetList<IconButton>(botoes)) {
          expect(b.onPressed, isNull);
        }
        expect(c.read(acessoRapidoProvider).ids!.length, 6);
      });
      expect(_resumo(erros), isEmpty);
    });

    testWidgets('Concluir visivel e fecha; fechar sem Concluir nao perde', (
      t,
    ) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento']);
        await abrir(t);
        await t.tap(find.byTooltip('Remover Agenda'));
        await t.pumpAndSettle();
        final botao = find.text('Concluir');
        expect(botao, findsOneWidget);
        final r = t.getRect(botao);
        expect(r.bottom, lessThanOrEqualTo(800));
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(360));
        // fecha arrastando a folha para baixo
        await t.drag(find.text('Concluir'), const Offset(0, 600));
        await t.pumpAndSettle();
        expect(find.text('Concluir'), findsNothing);
        expect(c.read(acessoRapidoProvider).ids, ['atendimento']);
      });
      expect(_resumo(erros), isEmpty);
    });

    testWidgets('Restaurar padrao pede confirmacao e aplica na hora', (
      t,
    ) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda']);
        await abrir(t);
        await t.tap(find.text('Restaurar padrão'));
        await t.pumpAndSettle();
        expect(c.read(acessoRapidoProvider).ids, ['agenda']);
        await t.tap(find.text('Restaurar'));
        await t.pumpAndSettle();
        expect(c.read(acessoRapidoProvider).ids, isNull);
      });
      expect(_resumo(erros), isEmpty);
    });
  });

  group('regra de rolagem durante o arrasto', () {
    testWidgets(
      '(a) Acesso rapido visivel: arrastar perto das bordas nao rola',
      (t) async {
        late ProviderContainer c;
        final erros = await capturandoErros(() async {
          c = await montarInicioReal(t, ['agenda', 'atendimento'], altura: 700);
          final ctrl = c.read(arrastoAcessoRapidoProvider);
          final rolagem = ctrl.rolagem!;
          expect(rolagem.offset, 0);
          final g = await t.startGesture(
            t.getCenter(_noModulo('Colaboradores')),
          );
          await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
          await g.moveBy(const Offset(0, -12));
          await t.pump();
          expect(ctrl.ativo, isTrue);
          for (final y in [300.0, 640.0, 120.0, 650.0]) {
            await g.moveTo(Offset(180, y));
            for (var i = 0; i < 10; i++) {
              await t.pump(const Duration(milliseconds: 100));
            }
          }
          expect(rolagem.offset, 0);
          await g.up();
          await t.pumpAndSettle();
        });
        expect(_resumo(erros), isEmpty);
      },
    );

    testWidgets('(b) Acesso rapido fora da tela: sobe so ate aparecer', (
      t,
    ) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento'], altura: 700);
        final ctrl = c.read(arrastoAcessoRapidoProvider);
        final rolagem = ctrl.rolagem!;
        rolagem.jumpTo(250);
        await t.pumpAndSettle();
        expect(ctrl.acessoVisivel, isFalse);
        final g = await t.startGesture(t.getCenter(_noModulo('Colaboradores')));
        await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
        await g.moveBy(const Offset(0, -12));
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(ctrl.acessoVisivel, isTrue);
        final parou = rolagem.offset;
        expect(parou, lessThan(250));
        expect(parou, greaterThan(0));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(rolagem.offset, parou); // parou: nao continua subindo
        await g.up();
        await t.pumpAndSettle();
      });
      expect(_resumo(erros), isEmpty);
    });

    testWidgets('(c) deslizar rapido sobre um cartao rola e nao arrasta', (
      t,
    ) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento'], altura: 700);
        final ctrl = c.read(arrastoAcessoRapidoProvider);
        final rolagem = ctrl.rolagem!;
        final g = await t.startGesture(t.getCenter(_noModulo('Colaboradores')));
        for (var i = 0; i < 6; i++) {
          await g.moveBy(const Offset(0, -30));
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(ctrl.ativo, isFalse);
        await g.up();
        await t.pumpAndSettle();
        expect(rolagem.offset, greaterThan(50));
        expect(ctrl.ativo, isFalse);
      });
      expect(_resumo(erros), isEmpty);
    });

    testWidgets('com cartao levantado a rolagem manual fica bloqueada', (
      t,
    ) async {
      late ProviderContainer c;
      final erros = await capturandoErros(() async {
        c = await montarInicioReal(t, ['agenda', 'atendimento'], altura: 700);
        final ctrl = c.read(arrastoAcessoRapidoProvider);
        final g = await t.startGesture(t.getCenter(_noModulo('Colaboradores')));
        await t.pump(kLongPressTimeout + const Duration(milliseconds: 100));
        await g.moveBy(const Offset(0, -12));
        await t.pump();
        expect(ctrl.ativo, isTrue);
        final fisica = t
            .widget<CustomScrollView>(find.byType(CustomScrollView).first)
            .physics;
        expect(fisica, isA<NeverScrollableScrollPhysics>());
        await g.up();
        await t.pumpAndSettle();
        expect(
          t
              .widget<CustomScrollView>(find.byType(CustomScrollView).first)
              .physics,
          isNot(isA<NeverScrollableScrollPhysics>()),
        );
      });
      expect(_resumo(erros), isEmpty);
    });
  });
}
