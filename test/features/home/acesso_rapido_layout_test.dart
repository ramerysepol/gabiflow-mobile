import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_layout.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_selecao.dart';
import 'package:gabiflow_mobile/features/home/presentation/providers/acesso_rapido_provider.dart';
import 'package:gabiflow_mobile/features/home/presentation/widgets/acesso_rapido.dart';

void main() {
  test('grade cabe na largura, 2 linhas no maximo em tela estreita', () {
    for (final tela in [320.0, 360.0, 412.0, 720.0]) {
      final util = tela - 32;
      for (var n = 1; n <= 6; n++) {
        final g = calcularGrade(util, n);
        final total =
            g.larguraAtalho * g.colunas + espacoAcessoRapido * (g.colunas - 1);
        expect(total, lessThanOrEqualTo(util + 0.01), reason: '$tela/$n');
        expect(g.larguraAtalho, greaterThanOrEqualTo(88), reason: '$tela/$n');
        expect(g.linhas, tela < 600 ? lessThanOrEqualTo(2) : 1);
      }
    }
    expect(calcularGrade(328, 6).colunas, 3);
    expect(calcularGrade(328, 4).colunas, 2);
    expect(calcularGrade(688, 6).colunas, 6);
    expect(calcularGrade(328, 0).linhas, 0);
  });

  Future<void> monta(
    WidgetTester t,
    double largura,
    double escalaTexto,
    List<String> ids,
  ) async {
    t.view.physicalSize = Size(largura, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          secoesAcessoRapidoProvider.overrideWithValue(
            secoesAcessoRapido(
              permissoesDoUsuario: const ['*'],
              features: null,
            ),
          ),
          acessoRapidoProvider.overrideWith(
            (ref) => _Fixo(EscolhaAcessoRapido(carregado: true, ids: ids)),
          ),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(largura, 900),
              textScaler: TextScaler.linear(escalaTexto),
            ),
            child: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: SingleChildScrollView(child: AcessoRapido()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final largura in [320.0, 360.0, 720.0]) {
    for (final escala in [1.0, 1.6]) {
      testWidgets('6 atalhos sem estouro: $largura dp, fonte x$escala', (
        t,
      ) async {
        await monta(t, largura, escala, [
          'colaboradores',
          'whatsapp_gestao',
          'acao_destinacao',
          'projetos_lei',
          'acao_municipe',
          'configuracoes',
        ]);
        expect(t.takeException(), isNull);
        expect(find.text('Colaboradores'), findsOneWidget);
      });
    }
  }

  testWidgets('sem atalhos mostra o botao de personalizar', (t) async {
    await monta(t, 360, 1, const []);
    expect(find.text('Personalizar acesso rápido'), findsOneWidget);
  });
}

class _Fixo extends AcessoRapidoNotifier {
  _Fixo(EscolhaAcessoRapido e) : super(null) {
    state = e;
  }
}
