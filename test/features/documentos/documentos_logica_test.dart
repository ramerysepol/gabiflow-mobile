import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/documentos/data/documento_modelos.dart';
import 'package:gabiflow_mobile/features/documentos/domain/documento_corpos.dart';
import 'package:gabiflow_mobile/features/documentos/domain/documento_filtro.dart';
import 'package:gabiflow_mobile/features/documentos/domain/documento_vocab.dart';

void main() {
  group('corpos', () {
    test('gerar avulso não envia demanda e inclui munícipe', () {
      final m = corpoGerar(
        const FormDocumento(
          assunto: ' Rota de ônibus ',
          destinatarioNome: 'Ana',
        ),
        eleitorId: 7,
      );
      expect(m['subject'], 'Rota de ônibus');
      expect(m['constituentId'], 7);
      expect(m.containsKey('demandId'), isFalse);
      expect(m.containsKey('purpose'), isFalse);
      expect(m['recipientAddressing'], tratamentoPadrao);
    });

    test('validação exige tipo e assunto', () {
      expect(validarForm(const FormDocumento(assunto: 'ab')).keys, ['assunto']);
      expect(validarForm(const FormDocumento(tipo: 'x', assunto: 'abc')).keys, [
        'tipo',
      ]);
      expect(validarForm(const FormDocumento(assunto: 'abc')), isEmpty);
    });

    test('salvar avulso não marca fromDemand', () {
      final m = corpoSalvarAvulso(
        tipo: 'oficio',
        titulo: '',
        assunto: 'Assunto',
        conteudo: 'x',
        html: '<p>x</p>',
        numero: '',
      );
      expect(m['titulo'], 'Assunto');
      expect(m.containsKey('fromDemand'), isFalse);
      expect(m.containsKey('numero_documento'), isFalse);
    });

    test('gerar avulso leva pedido e instruções, sem aiContext', () {
      final m = corpoGerar(
        const FormDocumento(
          assunto: 'Rota',
          pedido: 'Incluir a rota 12',
          instrucoes: 'Tom firme',
        ),
      );
      expect(m['pedido'], 'Incluir a rota 12');
      expect(m['instrucoes'], 'Tom firme');
      expect(m.containsKey('aiContext'), isFalse);
    });

    test('corpoEditar manda só texto puro, sem html_content', () {
      final m = corpoEditar(titulo: ' T ', conteudo: 'a < b');
      expect(m['titulo'], 'T');
      expect(m['conteudo'], 'a < b');
      expect(m.containsKey('html_content'), isFalse);
    });
  });

  group('filtro por período', () {
    final agora = DateTime(2026, 11, 11, 15);
    final docs = [
      DateTime(2026, 11, 11, 8),
      DateTime(2026, 10, 20),
      DateTime(2026, 9, 1),
      null,
    ];
    List<DateTime?> f(PeriodoDocumento p) =>
        filtrarPorPeriodo<DateTime?>(docs, p, (d) => d, agora: agora);

    test(
      'todos mantém tudo',
      () => expect(f(PeriodoDocumento.todos), hasLength(4)),
    );
    test('hoje', () => expect(f(PeriodoDocumento.hoje), [docs[0], null]));
    test('semana', () => expect(f(PeriodoDocumento.semana), [docs[0], null]));
    test(
      'mês',
      () => expect(f(PeriodoDocumento.mes), [docs[0], docs[1], null]),
    );
    test('ano', () => expect(f(PeriodoDocumento.ano), hasLength(4)));

    test('copyWith limpa o tipo com null', () {
      final a = const FiltroDocumentos(tipo: 'oficio').copyWith(tipo: null);
      expect(a.tipo, isNull);
      expect(const FiltroDocumentos(busca: 'x').temFiltro, isTrue);
    });
  });

  group('modelos', () {
    test('linha aceita formato mobile e web', () {
      final a = DocumentoLinha.fromJson({
        'id': 1,
        'tipo': 'oficio',
        'titulo': 'A',
        'demanda_id': 3,
        'created_at': '2026-11-01T10:00:00Z',
      });
      final b = DocumentoLinha.fromJson({
        'id': '2',
        'type': 'parecer',
        'title': 'B',
        'demanda_titulo': 'D',
      });
      expect(a.demandaId, 3);
      expect(b.tipo, 'parecer');
      expect(b.titulo, 'B');
      expect(b.demandaTitulo, 'D');
    });

    test('detalhe lê vínculos', () {
      final d = DocumentoDetalhe.fromJson({
        'id': 5,
        'tipo': 'oficio',
        'titulo': 'T',
        'conteudo': '<p>c</p>',
        'demanda_id': 8,
        'eleitor_id': 1,
        'numero_documento': '12/2026',
      });
      expect(d.demandaId, 8);
      expect(d.texto, 'c');
      expect(d.eleitorId, 1);
      expect(d.numero, '12/2026');
    });

    test('rótulos', () {
      expect(rotuloTipo('mocao'), 'Moção');
      expect(rotuloTipo('zzz'), 'zzz');
      expect(rotuloStatus('rascunho'), 'Rascunho');
    });
  });
}
