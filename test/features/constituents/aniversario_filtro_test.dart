import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_filters.dart';
import 'package:gabiflow_mobile/features/constituents/domain/aniversario_filtro.dart';
import 'package:gabiflow_mobile/features/constituents/domain/lista_vazia_municipes.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/widgets/lista/barra_selecao_municipes.dart';
import 'package:gabiflow_mobile/features/constituents/presentation/widgets/lista/mascara_dia_mes.dart';

const _v = ConstituentFilters.vazios;
final _hoje = _v.copyWith(aniversariantes: 'hoje');
final _mes = _v.copyWith(aniversariantes: 'mes');
final _dia = _v.copyWith(
  modoAniversario: ModoAniversario.dia,
  aniversarioDia: '12/11',
);
final _periodo = _v.copyWith(
  modoAniversario: ModoAniversario.intervalo,
  aniversarioDe: '01/11',
  aniversarioAte: '30/11',
);

void main() {
  group('chip de aniversário', () {
    test('rótulo para cada combinação', () {
      expect(rotuloChipAniversario(_v), 'Aniversariantes');
      expect(rotuloChipAniversario(_hoje), 'Aniversário: hoje');
      expect(rotuloChipAniversario(_mes), 'Aniversário: este mês');
      expect(rotuloChipAniversario(_dia), 'Aniversário: 12/11');
      expect(rotuloChipAniversario(_periodo), 'Aniversário: 01/11 a 30/11');
    });

    test('modo dia sem data não conta como filtro', () {
      final f = _v.copyWith(modoAniversario: ModoAniversario.dia);
      expect(temFiltroAniversario(f), isFalse);
      expect(rotuloChipAniversario(f), 'Aniversariantes');
    });

    test('semAniversario preserva os outros filtros', () {
      final f = semAniversario(_dia.copyWith(cidade: 'Salvador'));
      expect(temFiltroAniversario(f), isFalse);
      expect(f.cidade, 'Salvador');
    });
  });

  group('validação dd/MM', () {
    ResultadoAniversario v(
      ConstituentFilters f, {
      String dia = '',
      String de = '',
      String ate = '',
      bool exigir = true,
    }) => validarAniversario(
      f,
      dia: dia,
      de: de,
      ate: ate,
      exigirPreenchido: exigir,
    );
    final modoDia = _v.copyWith(modoAniversario: ModoAniversario.dia);
    final modoPer = _v.copyWith(modoAniversario: ModoAniversario.intervalo);

    test('dia válido é normalizado', () {
      final r = v(modoDia, dia: '5/3');
      expect(r.erro, isNull);
      expect(r.filtros!.aniversarioDia, '05/03');
    });
    test('dia inexistente e formato inválido têm mensagens distintas', () {
      expect(v(modoDia, dia: '31/04').erro, contains('não existe'));
      expect(v(modoDia, dia: 'abc').erro, contains('formato'));
    });
    test('29/02 é aceito', () => expect(v(modoDia, dia: '29/02').erro, isNull));
    test('vazio: erro quando exigido, ignorado quando não', () {
      expect(v(modoDia).erro, contains('Informe'));
      expect(v(modoDia, exigir: false).erro, isNull);
    });
    test('período incompleto é erro', () {
      expect(v(modoPer, de: '01/11').erro, contains('duas datas'));
      expect(v(modoPer, ate: '30/11').erro, contains('duas datas'));
      expect(v(modoPer).erro, contains('duas datas'));
    });
    test('período válido', () {
      final r = v(modoPer, de: '1/11', ate: '3011');
      expect(r.filtros!.aniversarioDe, '01/11');
      expect(r.filtros!.aniversarioAte, '30/11');
    });
    test('período com data inexistente', () {
      expect(
        v(modoPer, de: '01/11', ate: '31/11').erro,
        contains('não existe'),
      );
    });
    test('modo dia limpa o atalho hoje/mês', () {
      final r = v(modoDia.copyWith(aniversariantes: 'hoje'), dia: '12/11');
      expect(r.filtros!.aniversariantes, isNull);
    });
  });

  test('máscara dd/MM', () {
    const m = MascaraDiaMes();
    String f(String t) => m
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: t))
        .text;
    expect(f('1'), '1');
    expect(f('12'), '12');
    expect(f('121'), '12/1');
    expect(f('1211'), '12/11');
    expect(f('12/11'), '12/11');
    expect(f('12/1199'), '12/11');
    expect(f('a1b2'), '12');
  });

  group('lista vazia', () {
    ListaVaziaMunicipes l(
      ConstituentFilters f, {
      String busca = '',
      bool pode = true,
    }) => montarListaVazia(filtros: f, busca: busca, podeCriar: pode);

    test('aniversário: títulos e ações', () {
      expect(l(_hoje).titulo, 'Nenhum aniversariante hoje');
      expect(l(_mes).titulo, 'Nenhum aniversariante neste mês');
      expect(l(_dia).titulo, 'Nenhum aniversariante em 12/11');
      expect(l(_periodo).titulo, 'Nenhum aniversariante entre 01/11 e 30/11');
      for (final f in [_hoje, _mes, _dia, _periodo]) {
        final r = l(f);
        expect(r.mostrarEscolherData, isTrue);
        expect(r.mostrarCadastrar, isFalse);
        expect(r.rotuloLimpar, 'Limpar filtros');
      }
    });
    test('aniversário com outros filtros ou busca ajusta o texto', () {
      final puro = l(_hoje).subtitulo;
      expect(l(_hoje.copyWith(cidade: 'X')).subtitulo, isNot(puro));
      expect(l(_hoje, busca: 'ana').subtitulo, isNot(puro));
      expect(l(_hoje, busca: 'ana').mostrarCadastrar, isFalse);
    });
    test('outros filtros', () {
      final r = l(_v.copyWith(cidade: 'X'));
      expect(r.titulo, 'Nenhum munícipe corresponde aos filtros');
      expect(r.mostrarAjustar, isTrue);
      expect(r.mostrarCadastrar, isFalse);
      expect(r.rotuloLimpar, 'Limpar filtros');
    });
    test('só busca', () {
      final r = l(_v, busca: 'zé');
      expect(r.mostrarCadastrar, isFalse);
      expect(r.rotuloLimpar, 'Limpar busca');
    });
    test('base vazia: cadastrar só com permissão', () {
      expect(l(_v).mostrarCadastrar, isTrue);
      expect(l(_v).rotuloLimpar, isNull);
      expect(l(_v, pode: false).mostrarCadastrar, isFalse);
    });
  });

  test('texto da barra de seleção', () {
    expect(textoBarraSelecao(0), 'Toque nos munícipes para selecionar');
    expect(textoBarraSelecao(2), '2 selecionado(s)');
  });
}
