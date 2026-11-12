import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/dados_pessoais_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/filtros_extras.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/texto_formatacao.dart';

void main() {
  test('capitalizarFrase', () {
    expect(capitalizarFrase('SUPERIOR COMPLETO'), 'Superior completo');
    expect(capitalizarFrase(null), '');
    expect(capitalizarFrase('  '), '');
  });

  test('formatarNascimento', () {
    expect(formatarNascimento('1980-03-25'), '25/03/1980');
    expect(formatarNascimento('1980-03-25T00:00:00.000Z'), '25/03/1980');
    expect(formatarNascimento(null), isNull);
    expect(formatarNascimento('x'), isNull);
  });

  test('DadosPessoaisModel oculta vazios', () {
    final d = DadosPessoaisModel.fromJson({
      'idade': 45,
      'genero': '',
      'ocupacao': null,
    });
    expect(d.idade, 45);
    expect(d.genero, isNull);
    expect(d.ocupacao, isNull);
  });

  test('FiltrosExtras query e contagem', () {
    const f = FiltrosExtras(
      municipio: 'Salvador',
      partido: 'PT',
      situacao: 'todos',
    );
    expect(f.ativos, 2);
    expect(f.toQuery(), {'municipio': 'Salvador', 'partido': 'PT'});
    expect(f.copyWith(situacao: 'eleito').toQuery()['situacao'], 'eleito');
    expect(const FiltrosExtras().ativos, 0);
  });
}
