import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/profile/domain/parlamentar_modelo.dart';

void main() {
  test('fromJson/toJson preservam o contrato da web', () {
    final p = Parlamentar.fromJson({
      'name': 'Fulano',
      'position': 'Vereador',
      'party': 'PT',
      'address': 'Rua A',
      'logo': 'data:image/png;base64,AAAA',
      'footerText': 'rodapé',
      'mostrarTextoCabecalhoPdf': false,
      'sequencialTse': '123',
      'anoEleicao': 2024,
      'ufEleicao': 'BA',
      'municipioIbge': '2927408',
    });
    expect(p.anoEleicao, 2024);
    expect(p.mostrarTextoCabecalhoPdf, false);
    final j = p.toJson();
    expect(j['footer_text'], 'rodapé');
    expect(j['sequencialTse'], '123');
    expect(j['anoEleicao'], 2024);
  });
  test('campos obrigatórios iguais aos da web', () {
    expect(const Parlamentar().camposFaltando(), [
      'Nome',
      'Cargo',
      'Partido',
      'Endereço',
      'Logomarca',
    ]);
    final ok = const Parlamentar(
      nome: 'a',
      cargo: 'b',
      partido: 'c',
      endereco: 'd',
      logo: 'e',
    ).camposFaltando();
    expect(ok, isEmpty);
  });
}
