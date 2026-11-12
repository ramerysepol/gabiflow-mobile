import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_layout.dart';
import 'package:gabiflow_mobile/features/home/domain/arrasto_geometria.dart';

void main() {
  const alturaLinha = 64.0;

  for (final tela in [320.0, 360.0, 412.0, 720.0]) {
    final largura = tela - 32;
    for (var n = 1; n <= 6; n++) {
      test('centro de cada celula: $tela dp, $n itens', () {
        final g = calcularGrade(largura, n);
        for (var i = 0; i < n; i++) {
          final linha = i ~/ g.colunas;
          final naLinha = n - linha * g.colunas < g.colunas
              ? n - linha * g.colunas
              : g.colunas;
          final larguraLinha =
              naLinha * g.larguraAtalho + (naLinha - 1) * espacoAcessoRapido;
          final inicio = (largura - larguraLinha) / 2;
          final col = i - linha * g.colunas;
          final cx =
              inicio +
              col * (g.larguraAtalho + espacoAcessoRapido) +
              g.larguraAtalho / 2;
          final cy =
              linha * (alturaLinha + espacoAcessoRapido) + alturaLinha / 2;
          final a = acertarSlot(
            x: cx,
            y: cy,
            largura: largura,
            slots: n,
            alturaLinha: alturaLinha,
          );
          expect(a?.indice, i, reason: 'celula $i');
          expect(a?.sobreCartao, isTrue);
        }
      });
    }
  }

  test('espaco entre cartoes: celula mais proxima, mas fora do cartao', () {
    final g = calcularGrade(328, 6); // 3 colunas
    final xEspaco = g.larguraAtalho + espacoAcessoRapido / 2;
    final a = acertarSlot(
      x: xEspaco,
      y: 20,
      largura: 328,
      slots: 6,
      alturaLinha: alturaLinha,
    );
    expect(a!.sobreCartao, isFalse);
    expect(a.indice, anyOf(0, 1));
    final v = acertarSlot(
      x: 40,
      y: alturaLinha + espacoAcessoRapido / 2,
      largura: 328,
      slots: 6,
      alturaLinha: alturaLinha,
    );
    expect(v!.sobreCartao, isFalse);
  });

  test(
    'linha incompleta centralizada: vazio ao lado vira o item mais perto',
    () {
      // 5 itens em 328 dp: 2a linha tem 2 cartoes centralizados.
      final g = calcularGrade(328, 5);
      const y = alturaLinha + espacoAcessoRapido + 10;
      final esquerda = acertarSlot(
        x: 2,
        y: y,
        largura: 328,
        slots: 5,
        alturaLinha: alturaLinha,
      );
      final direita = acertarSlot(
        x: 326,
        y: y,
        largura: 328,
        slots: 5,
        alturaLinha: alturaLinha,
      );
      expect(g.colunas, 3);
      expect(esquerda, const AcertoGrade(3, sobreCartao: false));
      expect(direita, const AcertoGrade(4, sobreCartao: false));
    },
  );

  test('fora da grade devolve nulo', () {
    AcertoGrade? a(double x, double y) => acertarSlot(
      x: x,
      y: y,
      largura: 328,
      slots: 4,
      alturaLinha: alturaLinha,
    );
    expect(a(100, -margemSuperiorArrasto - 1), isNull);
    expect(a(100, 2 * alturaLinha + 8 + margemInferiorArrasto + 1), isNull);
    expect(a(-margemLateralArrasto - 1, 10), isNull);
    expect(a(328 + margemLateralArrasto + 1, 10), isNull);
    expect(a(100, -10), isNotNull); // sobre o cabecalho ainda conta
  });

  test('grade vazia: qualquer ponto da faixa e a posicao 0', () {
    final a = acertarSlot(
      x: 100,
      y: 10,
      largura: 328,
      slots: 0,
      alturaLinha: 48,
    );
    expect(a, const AcertoGrade(0, sobreCartao: true));
    expect(
      acertarSlot(x: 100, y: 300, largura: 328, slots: 0, alturaLinha: 48),
      isNull,
    );
  });
}
