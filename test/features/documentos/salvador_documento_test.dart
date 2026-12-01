import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/data/models/documento_model.dart';
import 'package:gabiflow_mobile/features/documentos/domain/texto_legivel.dart';
import 'package:gabiflow_mobile/features/documentos/presentation/providers/salvador_documento.dart';

void main() {
  test('cria uma vez e só edita quando o texto muda', () async {
    final criados = <String>[];
    final editados = <(int, String)>[];
    final s = SalvadorDocumento(
      criar: (t) async {
        criados.add(t);
        return const DocumentoSalvo(id: 31, numero: '12/2026');
      },
      editar: (id, t) async => editados.add((id, t)),
    );
    expect(await s.garantir('um'), 31);
    expect(await s.garantir('um'), 31);
    expect(await s.garantir('dois'), 31);
    expect(criados, ['um']);
    expect(editados, [(31, 'dois')]);
    expect(s.numero, '12/2026');
  });

  group('modelos novos', () {
    test('gerado usa `texto` do servidor', () {
      final g = DocumentoGerado.fromJson({
        'conteudo': '<p>Olá</p>',
        'texto': 'Olá',
        'html': '<html/>',
        'numero_documento': '1/2026',
        'destinatario': {'instituicao': 'Prefeitura'},
      });
      expect(g.texto, 'Olá');
      expect(g.destinatarioInstituicao, 'Prefeitura');
    });

    test('servidor antigo sem `texto`: conteudo vira texto legível', () {
      final g = DocumentoGerado.fromJson({
        'conteudo': '```html\n<p>Primeiro</p><p>Segundo</p>\n```',
      });
      expect(g.texto, 'Primeiro\n\nSegundo');
      expect(g.texto, isNot(contains('<')));
    });

    test('demanda lê pedidoLimpo e o trecho do pedido da lista', () {
      final d = DemandaDetalhe.fromJson({
        'id': 1,
        'titulo': 'T',
        'descricao': 'Texto bruto',
        'pedidoLimpo': 'Pedido limpo',
      });
      expect(d.pedidoLimpo, 'Pedido limpo');
      expect(d.pedidoParaDocumento, 'Pedido limpo');
      expect(d.trechoPedido, 'Texto bruto');
      final antigo = DemandaDetalhe.fromJson({
        'id': 1,
        'titulo': 'T',
        'descricao': 'Só descrição',
      });
      expect(antigo.pedidoParaDocumento, 'Só descrição');
    });
  });

  test('texto legível aparece igual ao servidor para texto já limpo', () {
    expect(textoLegivel('A\n\nB'), 'A\n\nB');
  });
}
