import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/etiqueta_modelo.dart';

void main() {
  const base = ModeloEtiqueta(nome: 'Pimaco 6182');

  test('padrão da web é válido e cabe na folha', () {
    expect(validarModeloEtiqueta(base), isNull);
    expect(avisoDeEncaixe(base), isNull);
  });

  test('validação dos números', () {
    expect(validarModeloEtiqueta(base.copiarCom(nome: '  ')), contains('nome'));
    expect(
      validarModeloEtiqueta(base.copiarCom(colunas: 0)),
      contains('Colunas'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(linhas: 0)),
      contains('Linhas'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 3)),
      contains('fonte'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 73)),
      contains('fonte'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(margemTopo: -1)),
      contains('Margem'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(espacoVertical: -0.1)),
      contains('Espaço'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(larguraEtiqueta: 0)),
      contains('etiqueta'),
    );
    expect(
      validarModeloEtiqueta(base.copiarCom(larguraPapel: 0)),
      contains('papel'),
    );
    expect(validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 4)), isNull);
    expect(validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 72)), isNull);
  });

  test('área da grade e aviso de encaixe', () {
    final a = areaDaGrade(base);
    expect(a.largura, closeTo(4.7 + 2 * 101.6, 1e-9));
    expect(a.altura, closeTo(15.5 + 10 * 25.4, 1e-9));
    final grande = base.copiarCom(colunas: 3);
    expect(avisoDeEncaixe(grande), contains('largura'));
    expect(avisoDeEncaixe(base.copiarCom(linhas: 12)), contains('altura'));
  });

  test('posições das etiquetas respeitam margens e espaços', () {
    final m = base.copiarCom(
      colunas: 2,
      linhas: 2,
      larguraEtiqueta: 50,
      alturaEtiqueta: 20,
      margemEsquerda: 5,
      margemTopo: 10,
      espacoHorizontal: 2,
      espacoVertical: 3,
    );
    final p = posicoesDasEtiquetas(m);
    expect(p.length, 4);
    expect((p[0].x, p[0].y), (5, 10));
    expect((p[1].x, p[1].y), (57, 10));
    expect((p[2].x, p[2].y), (5, 33));
    expect((p[3].x, p[3].y), (57, 33));
  });

  test('escala da prévia cabe na caixa pelo menor eixo', () {
    expect(escalaDaPrevia(base, 210, 1000), closeTo(1, 1e-9));
    expect(escalaDaPrevia(base, 1000, 297), closeTo(1, 1e-9));
    expect(escalaDaPrevia(base.copiarCom(larguraPapel: 0), 100, 100), 0);
  });

  test('json: lê numéricos como texto e envia o conjunto completo', () {
    final m = ModeloEtiqueta.fromJson({
      'id': 7,
      'name': 'X',
      'paper_type': 'Carta',
      'paper_width_mm': '215.90',
      'paper_height_mm': 279.4,
      'columns': 3,
      'rows': '8',
      'label_width_mm': '66.7',
      'label_height_mm': 25,
      'margin_top_mm': '12.7',
      'margin_left_mm': 4,
      'font_size': 10,
      'gap_horizontal_mm': null,
      'gap_vertical_mm': '0',
      'active': false,
    });
    expect(m.id, 7);
    expect(m.larguraPapel, 215.9);
    expect(m.linhas, 8);
    expect(m.espacoHorizontal, 0);
    expect(m.ativo, isFalse);
    final j = m.toJson();
    expect(j.length, 14);
    expect(j['columns'], 3);
    expect(j['name'], 'X');
  });

  test('lerNumero aceita vírgula', () {
    expect(lerNumero('101,6'), 101.6);
    expect(lerNumero(' 4.7 '), 4.7);
    expect(lerNumero('abc'), isNull);
  });

  test('papéis oferecidos', () {
    expect(papeisEtiqueta.keys, ['A4', 'Carta', 'Ofício']);
  });
}
