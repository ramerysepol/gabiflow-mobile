import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/campanha_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/formatacao_gestao.dart';

void main() {
  test('lerDestinatarios ignora cabecalho e numeros curtos, aceita ;', () {
    final l = lerDestinatarios(
      'telefone,nome\n(71) 99999-8888;João\n123\n"5571988887777","Maria"',
    );
    expect(l.length, 2);
    expect(l[0].telefone, '71999998888');
    expect(l[0].variaveis, ['João']);
    expect(l[1].variaveis, ['Maria']);
  });

  test('telefone: 55 automatico e validacao', () {
    expect(telefoneParaMeta('71999998888'), '5571999998888');
    expect(telefoneValido('71999998888'), isTrue);
    expect(motivoTelefoneInvalido('1234567890123456'), contains('longo'));
    expect(motivoTelefoneInvalido('5510999998888'), contains('DDD'));
    expect(motivoTelefoneInvalido(''), 'Número vazio');
  });

  test('resumo conta invalidos, duplicados e variaveis faltando', () {
    final l = lerDestinatarios('71999998888,A\n71999998888\n5500999998888,B');
    final r = resumirDestinatarios(l, variaveisExigidas: 1);
    expect(r.total, 3);
    expect(r.validos, 2);
    expect(r.invalidos, 1);
    expect(r.duplicados, 1);
    expect(r.semVariaveis, 1);
  });

  test('regras de acao por status', () {
    expect(podePausarCampanha('agendada'), isTrue);
    expect(podePausarCampanha('em_andamento'), isFalse);
    expect(podeRetomarCampanha('pausada'), isTrue);
    expect(podeCancelarCampanha('concluida'), isFalse);
    expect(podeReagendarCampanha('pausada'), isTrue);
  });

  test('agendamento exige data futura', () {
    final agora = DateTime(2026, 11, 11, 10);
    expect(validarAgendamento(null, agora), isNotNull);
    expect(validarAgendamento(agora, agora), isNotNull);
    expect(
      validarAgendamento(agora.add(const Duration(minutes: 1)), agora),
      isNull,
    );
  });

  test('template: variaveis e midia do cabecalho', () {
    final comps = [
      {'type': 'HEADER', 'format': 'image'},
      {'type': 'BODY', 'text': 'Oi {{1}}, dia {{2}}'},
    ];
    expect(contarVariaveisTemplate(comps), 2);
    expect(midiaDoCabecalho(comps), 'IMAGE');
    expect(chaveUrlMidia('IMAGE'), 'headerImageUrl');
    expect(midiaDoCabecalho(const []), isNull);
  });

  test('taxa e formatos', () {
    expect(taxaPercentual(1, 3), 33.3);
    expect(taxaPercentual(1, 0), 0);
    expect(inteiroPtBr(12345), '12.345');
    expect(tempoRespostaSegundos(90), '2min');
    expect(tempoRespostaSegundos(0), '-');
    expect(percentual(12.5), '12,5%');
    expect(dataIso(DateTime(2026, 1, 5)), '2026-01-05');
  });
}
