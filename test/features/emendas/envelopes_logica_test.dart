import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/envelope_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/domain/emenda_form_logica.dart';
import 'package:gabiflow_mobile/features/emendas/domain/envelope_logica.dart';
import 'package:gabiflow_mobile/features/emendas/domain/filtros_emenda.dart';

void main() {
  group('FiltrosEmenda', () {
    test('toQuery só leva o que foi preenchido, com página e limite', () {
      expect(const FiltrosEmenda().toQuery(), {'page': 1, 'limit': 24});
      const f = FiltrosEmenda(ano: 2026, esfera: 'federal', busca: '  saúde ');
      expect(f.toQuery(), {
        'ano': 2026,
        'esfera': 'federal',
        'q': 'saúde',
        'page': 1,
        'limit': 24,
      });
    });

    test('mudar filtro volta à página 1; comPagina mantém os filtros', () {
      const f = FiltrosEmenda(ano: 2026, pagina: 3);
      expect(f.copyWith(status: 'planejada').pagina, 1);
      expect(f.copyWith(ano: null).ano, isNull);
      expect(f.copyWith(tipo: 'bancada').ano, 2026);
      final p = f.comPagina(4);
      expect(p.pagina, 4);
      expect(p.ano, 2026);
    });

    test('temFiltro ignora página e busca em branco', () {
      expect(const FiltrosEmenda(busca: '  ').temFiltro, isFalse);
      expect(const FiltrosEmenda(tipo: 'bancada').temFiltro, isTrue);
    });

    test('totalPaginas arredonda para cima e nunca passa de 1 para baixo', () {
      expect(totalPaginas(0, 24), 1);
      expect(totalPaginas(24, 24), 1);
      expect(totalPaginas(25, 24), 2);
    });
  });

  group('EmendaForm', () {
    test('título sugerido acompanha tipo e ano até ser editado', () {
      final f = EmendaForm(ano: 2026);
      expect(f.titulo, 'Emenda individual 2026');
      f
        ..tipo = 'bancada'
        ..ano = 2027;
      aplicarTituloSugerido(f);
      expect(f.titulo, 'Emenda bancada 2027');
      f
        ..titulo = 'Minha emenda'
        ..tituloEditado = true
        ..tipo = 'comissao';
      aplicarTituloSugerido(f);
      expect(f.titulo, 'Minha emenda');
    });

    test('valida título, ano e tamanhos como o schema da web', () {
      final f = EmendaForm(ano: 2026)..titulo = 'ab';
      expect(validarEmenda(f).keys, contains('titulo'));
      f
        ..titulo = 'Emenda ok'
        ..ano = 1999;
      expect(validarEmenda(f).keys, ['ano']);
      f
        ..ano = 2026
        ..numeroOficial = 'x' * 41;
      expect(validarEmenda(f).keys, ['numeroOficial']);
      f.numeroOficial = '';
      expect(validarEmenda(f), isEmpty);
    });

    test('corpo troca vazio por null e apara espaços', () {
      final f = EmendaForm(ano: 2026)
        ..titulo = '  Emenda X '
        ..valorTotal = 1500
        ..numeroOficial = ' '
        ..autorNome = ' Fulano '
        ..observacoes = '';
      final c = corpoEmenda(f);
      expect(c['titulo'], 'Emenda X');
      expect(c['valorTotal'], 1500);
      expect(c['numeroOficial'], isNull);
      expect(c['autorNome'], 'Fulano');
      expect(c['observacoes'], isNull);
      expect(c['esfera'], 'federal');
    });
  });

  group('envelope', () {
    test('segmentos incluem o destinado antes de empenhado/liquidado/pago', () {
      const t = TotaisEmenda(
        destinado: 10,
        empenhado: 5,
        liquidado: 3,
        pago: 1,
      );
      final s = segmentosEnvelope(t);
      expect(s.map((e) => e.chave), [
        'destinado',
        'empenhado',
        'liquidado',
        'pago',
      ]);
      expect(s.first.valor, 10);
    });

    test('saldo negativo e textos de contagem', () {
      expect(saldoNegativo(const TotaisEmenda(saldo: -1)), isTrue);
      expect(saldoNegativo(const TotaisEmenda(saldo: 0)), isFalse);
      expect(contagemEnvelopes(1), '1 envelope');
      expect(contagemEnvelopes(3), '3 envelopes');
    });

    test('ListaEmendasResultado lê NUMERIC como texto, totais e subtítulo', () {
      final r = ListaEmendasResultado.fromJson({
        'items': [
          {
            'id': 4,
            'ano': 2026,
            'esfera': 'federal',
            'tipo': 'individual',
            'numeroOficial': '202610',
            'titulo': 'Emenda individual 2026',
            'valorTotal': '1000000.00',
            'status': 'planejada',
            'totais': {'destinado': '400000', 'saldo': '600000'},
            'qtdDestinacoes': 1,
            'updatedAt': '2026-11-05T10:00:00Z',
          },
        ],
        'total': 1,
        'page': 1,
        'limit': 24,
        'totais': {
          'valorTotal': '1000000',
          'destinado': '400000',
          'saldo': '600000',
        },
      });
      expect(r.items.single.valorTotal, 1000000);
      expect(r.items.single.totais.saldo, 600000);
      expect(r.totais.valorTotal, 1000000);
      expect(r.totais.totais.destinado, 400000);
      expect(
        subtituloEmenda(r.items.single),
        '2026 · nº 202610 · 1 destinação',
      );
    });

    test(
      'EmendaDetalhe traz destinações, prazos e eventos (recentes primeiro)',
      () {
        final e = EmendaDetalhe.fromJson({
          'id': 4,
          'ano': 2026,
          'esfera': 'municipal',
          'tipo': 'impositiva',
          'titulo': 'Emenda X',
          'valorTotal': 10,
          'status': 'planejada',
          'autorNome': 'Fulano',
          'prazos': [
            {
              'id': 1,
              'emendaId': 4,
              'tipo': 'ldo',
              'descricao': 'LDO',
              'data': '2026-12-31',
              'diasRestantes': 10,
              'alertarDias': 7,
              'concluido': false,
            },
          ],
          'eventos': [
            {
              'id': 1,
              'tipo': 'criada',
              'descricao': 'a',
              'createdAt': '2026-01-01T00:00:00Z',
            },
            {
              'id': 2,
              'tipo': 'edicao',
              'descricao': 'b',
              'createdAt': '2026-02-01T00:00:00Z',
            },
          ],
        });
        expect(e.autorNome, 'Fulano');
        expect(e.prazos.single.emendaId, 4);
        expect(e.eventos.first.id, 2);
        expect(e.destinacoes, isEmpty);
      },
    );
  });
}
