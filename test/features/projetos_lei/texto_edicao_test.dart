import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/projetos_lei/data/projeto_lei_models.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/edicao_projeto.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/filtro_lista.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/texto_projeto.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/tipo_proposicao.dart';

void main() {
  final pl = {
    'ementa': 'Dispõe sobre X.',
    'casa_legislativa': 'Câmara Municipal',
    'artigos': [
      {
        'numero': 'Art. 1º',
        'caput': 'Fica instituído Y:',
        'incisos': [
          {
            'numero': 'I',
            'texto': 'primeiro',
            'alineas': [
              {'letra': 'a', 'texto': 'sub'},
            ],
          },
        ],
        'paragrafos': [
          {'numero': '§ 1º', 'texto': 'detalhe'},
        ],
      },
    ],
    'vigencia': 'Esta lei entra em vigor na data de sua publicação.',
    'justificativa': 'Primeiro.\n\nSegundo.',
  };

  test('linhasDoProjeto monta a hierarquia do PL', () {
    final l = linhasDoProjeto(pl);
    expect(l.map((e) => e.estilo), [
      EstiloLinha.rotulo,
      EstiloLinha.ementa,
      EstiloLinha.artigo,
      EstiloLinha.inciso,
      EstiloLinha.alinea,
      EstiloLinha.paragrafo,
      EstiloLinha.artigo,
      EstiloLinha.rotulo,
      EstiloLinha.corpo,
      EstiloLinha.corpo,
    ]);
    expect(l[2].texto, 'Art. 1º Fica instituído Y:');
    expect(l[3].texto, 'I - primeiro');
    expect(l[4].texto, 'a) sub');
  });

  test('proposicao leve usa corpo e titulos com #', () {
    final j = {
      'tipo': 'Indicacao',
      'ementa': 'E',
      'corpo': '# Titulo\n\nTexto longo aqui.',
    };
    expect(proposicaoLeve(j), isTrue);
    final l = linhasDoProjeto(j);
    expect(l.map((e) => e.estilo), [
      EstiloLinha.ementa,
      EstiloLinha.rotulo,
      EstiloLinha.corpo,
    ]);
    expect(proposicaoLeve(pl), isFalse);
  });

  test('numeracao e validacao', () {
    expect(numeroArtigo(3), 'Art. 3º');
    expect(numeroArtigo(12), 'Art. 12.');
    expect(numeroParagrafo(2), '§ 2º');
    expect(proximoInciso(0), 'I');
    expect(proximoInciso(3), 'IV');
    expect(validarProjetoCompleto(pl), isNull);
    expect(
      validarProjetoCompleto({...pl, 'artigos': <Object>[]}),
      contains('artigo'),
    );
    expect(validarProposicaoLeve({'ementa': 'ab', 'corpo': 'x'}), isNotNull);
  });

  test('corpoAtualizacao limpa numero vazio e omite motivo vazio', () {
    final c = corpoAtualizacao(tema: ' T ', numero: ' ', projetoJson: {'a': 1});
    expect(c['numero'], isNull);
    expect(c.containsKey('motivo'), isFalse);
    expect(c['tema'], 'T');
  });

  test('filtrarProjetos busca sem acento e filtra tipo', () {
    ProjetoLeiResumo p(int id, String tema, String? tipo) => ProjetoLeiResumo(
      id: id,
      tema: tema,
      ementa: '',
      esfera: 'estadual',
      status: 'rascunho',
      tipoProposicao: tipo,
    );
    final todos = [
      p(1, 'Iluminação pública', 'PL'),
      p(2, 'Rua X', 'Indicacao'),
    ];
    expect(filtrarProjetos(todos, busca: 'iluminacao').map((e) => e.id), [1]);
    expect(
      filtrarProjetos(todos, tipo: FiltroTipoProjeto.outras).map((e) => e.id),
      [2],
    );
  });

  test('detalhe aceita jsonb como texto', () {
    final d = ProjetoLeiDetalhe.fromJson({
      'id': 1,
      'tema': 'T',
      'ementa': 'E',
      'esfera': 'federal',
      'status': 'protocolado',
      'projeto_json': '{"artigos":[]}',
      'proposicao_legislativa_id': '9',
    });
    expect(d.projetoJson?['artigos'], isA<List<dynamic>>());
    expect(d.proposicaoLegislativaId, 9);
  });
}
