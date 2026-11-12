import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ideias/data/models/ideia.dart';
import 'package:gabiflow_mobile/features/ideias/domain/ideia_form_logica.dart';

void main() {
  const original = Ideia(
    id: 1,
    titulo: 'Gratuidade',
    esfera: 'municipal',
    status: 'analisada',
    descricao: 'Texto',
    tema: 'Transporte',
  );

  test('sem alteração não envia nenhum campo', () {
    const d = DadosIdeia(
      titulo: ' Gratuidade ',
      descricao: 'Texto',
      tema: 'Transporte',
      esfera: 'municipal',
    );
    expect(d.alteradosEm(original), isEmpty);
  });

  test('envia só o campo alterado', () {
    const d = DadosIdeia(
      titulo: 'Gratuidade',
      descricao: 'Texto novo',
      tema: 'Transporte',
      esfera: 'municipal',
    );
    expect(d.alteradosEm(original), {'descricao': 'Texto novo'});
  });

  test('descrição e tema nulos equivalem a vazio', () {
    const sem = Ideia(
      id: 2,
      titulo: 'A',
      esfera: 'estadual',
      status: 'rascunho',
    );
    const d = DadosIdeia(
      titulo: 'A',
      descricao: '',
      tema: '',
      esfera: 'estadual',
    );
    expect(d.alteradosEm(sem), isEmpty);
  });
}
