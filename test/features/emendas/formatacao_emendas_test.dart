import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/formatacao_emendas.dart';

void main() {
  test('percentual', () {
    expect(percentual(50, 200), 25);
    expect(percentual(10, 0), 0);
    expect(percentual(300, 200), 100);
  });

  group('prazoVisual', () {
    test('concluído, vencido, hoje, alerta e ok', () {
      expect(
        prazoVisual(concluido: true, diasRestantes: -5, alertarDias: 7).cor,
        SemaforoPrazo.concluido,
      );
      final v = prazoVisual(
        concluido: false,
        diasRestantes: -3,
        alertarDias: 7,
      );
      expect(v.cor, SemaforoPrazo.vencido);
      expect(v.texto, 'Venceu há 3 d');
      expect(
        prazoVisual(concluido: false, diasRestantes: 0, alertarDias: 7).texto,
        'Vence hoje',
      );
      expect(
        prazoVisual(concluido: false, diasRestantes: 5, alertarDias: 7).cor,
        SemaforoPrazo.alerta,
      );
      final ok = prazoVisual(
        concluido: false,
        diasRestantes: 30,
        alertarDias: 7,
      );
      expect(ok.cor, SemaforoPrazo.ok);
      expect(ok.texto, '30 dias');
    });
  });

  test('linkWhatsApp', () {
    expect(linkWhatsApp('(71) 99999-1234'), 'https://wa.me/5571999991234');
    expect(linkWhatsApp('5571999991234'), 'https://wa.me/5571999991234');
    expect(linkWhatsApp('1234'), isNull);
    expect(linkWhatsApp(null), isNull);
  });

  test('formatarTamanho', () {
    expect(formatarTamanho(null), '');
    expect(formatarTamanho(512), '512 B');
    expect(formatarTamanho(2048), '2 KB');
    expect(formatarTamanho(3 * 1024 * 1024), '3,0 MB');
  });

  test('tempoRelativo', () {
    final agora = DateTime(2026, 11, 11, 12);
    expect(tempoRelativo(null), '');
    expect(
      tempoRelativo(agora.subtract(const Duration(minutes: 5)), agora: agora),
      'há 5 min',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(hours: 3)), agora: agora),
      'há 3 h',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(days: 1)), agora: agora),
      'ontem',
    );
  });

  test('segmentosExecucao e link do lançamento vinculado', () {
    final s = segmentosExecucao(empenhado: 3, liquidado: 2, pago: 1);
    expect(s.map((e) => e.chave), ['empenhado', 'liquidado', 'pago']);
    expect(s.map((e) => e.valor), [3, 2, 1]);
    expect(
      urlLancarDespesaVinculada(42),
      '/home/financeiro/lancamentos/novo?emendaDestinacaoId=42',
    );
  });
}
