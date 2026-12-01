import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/etiqueta_chave.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/etiquetas_selecao.dart';

void main() {
  group('separarEtiqueta', () {
    test('nome com cor', () {
      final s = separarEtiqueta('Física:#10b981');
      expect(s.nome, 'Física');
      expect(s.cor, '#10b981');
    });
    test('item sem cor', () {
      final s = separarEtiqueta('Urgente');
      expect(s.nome, 'Urgente');
      expect(s.cor, isNull);
    });
    test('nome com dois-pontos: so o ultimo ":#" separa', () {
      final s = separarEtiqueta('Ação: fase 2:#EF4444');
      expect(s.nome, 'Ação: fase 2');
      expect(s.cor, '#ef4444');
    });
    test('dois-pontos sem cor fica no nome', () {
      expect(separarEtiqueta('Ação: fase 2').nome, 'Ação: fase 2');
    });
    test('cor invalida e descartada', () {
      final s = separarEtiqueta('X:#zzz');
      expect(s.nome, 'X');
      expect(s.cor, isNull);
    });
  });

  group('chaveEtiqueta', () {
    test('ignora acento, caixa e cor', () {
      final a = chaveDoItemEtiqueta('Física:#10b981');
      expect(a, 'fisica');
      expect(chaveEtiqueta('fisica'), a);
      expect(chaveDoItemEtiqueta('FISICA:#84cc16'), a);
    });
    test('espacos nas pontas e internos (inclusive U+00A0)', () {
      expect(chaveEtiqueta('  Ação   Social  '), 'acao social');
    });
  });

  group('EtiquetasSelecao', () {
    const catalogo = ['Física', 'Correios'];
    test('marca por chave e desmarca', () {
      final s = EtiquetasSelecao.dosItens(['Física:#10b981', 'Antiga']);
      expect(s.estaMarcada('Física'), isTrue);
      expect(s.estaMarcada('Correios'), isFalse);
      expect(s.foraDoCatalogo(catalogo), ['Antiga']);
      expect(s.paraEnviar(catalogo), ['Física', 'Antiga']);
      s.desmarcar('Física');
      expect(s.paraEnviar(catalogo), ['Antiga']);
    });
    test('sem repetir chave', () {
      final s = EtiquetasSelecao.dosItens(['Física:#10b981', 'fisica']);
      s.marcar('FISICA');
      expect(s.paraEnviar(catalogo), ['Física']);
    });
  });
}
