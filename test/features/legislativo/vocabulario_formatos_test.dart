import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/formatos.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/vocabulario.dart';

void main() {
  test('rotulos e tons iguais aos da web', () {
    expect(rotuloSituacaoGrupo('transformada_norma'), 'Virou norma');
    expect(rotuloSituacaoGrupo('desconhecida'), 'Não classificada');
    expect(tomSituacao('tramitando'), Tom.info);
    expect(tomSituacao('aprovada'), Tom.sucesso);
    expect(tomSituacao('arquivada'), Tom.perigo);
    expect(tomSituacao('retirada'), Tom.neutro);
    expect(tomSituacao('desconhecida'), Tom.aviso);
    expect(rotuloRelacao('coautor'), 'Coautor');
    expect(rotuloOrigem('projeto_lei'), 'Projeto do GabiFlow');
    expect(rotuloVoto(null), 'Não informado');
    expect(tomVoto('obstrucao'), Tom.laranja);
    expect(rotuloTipoAlerta('pauta'), 'Entrou em pauta');
    expect(rotuloTipoSessao('comissao'), 'Reunião de comissão');
    expect(tomPosicaoBriefing('contrario'), Tom.perigo);
    expect(rotuloPosicaoBriefing('atencao'), 'Atenção');
    expect(rotuloStatusBriefing('gerando'), 'Gerando');
    expect(rotuloRelacao('novo_valor'), 'novo_valor');
    expect(rotuloRelacao(null), '—');
  });

  test('dataLegivel trata meia-noite UTC como data pura', () {
    expect(dataLegivel(null), '—');
    expect(dataLegivel(DateTime.utc(2026, 11, 5)), '05/11/2026');
    expect(dataLegivel(DateTime(2026, 11, 5)), '05/11/2026');
    expect(dataLegivel(DateTime(2026, 11, 5, 14, 30)), '05/11/2026 14:30');
  });

  test('tempoRelativo', () {
    final agora = DateTime(2026, 11, 11, 12);
    expect(
      tempoRelativo(agora.subtract(const Duration(seconds: 20)), agora: agora),
      'agora',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(minutes: 5)), agora: agora),
      'há 5 min',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(hours: 3)), agora: agora),
      'há 3 h',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(hours: 30)), agora: agora),
      'ontem',
    );
    expect(
      tempoRelativo(agora.subtract(const Duration(days: 4)), agora: agora),
      'há 4 dias',
    );
    expect(tempoRelativo(null), '—');
  });

  test('textos e valores', () {
    expect(resumirTexto('  a   b  '), 'a b');
    expect(resumirTexto(null), '—');
    expect(resumirTexto('abcdefghij', 5), 'abcd…');
    expect(paraDataApi(DateTime(2026, 1, 5)), '2026-01-05');
    expect(plural(1, 'item', 'itens'), '1 item');
    expect(plural(2, 'item', 'itens'), '2 itens');
    expect(nomeProprio('ALICE DA SILVA'), 'Alice da Silva');
    expect(nomeProprio(null), '—');
    expect(reaisCurto(1500000), r'R$ 1,5 mi');
    expect(reaisCurto(2000000), r'R$ 2 mi');
    expect(reaisCurto(320000), r'R$ 320 mil');
    expect(reaisCurto(950), r'R$ 950,00');
  });
}
