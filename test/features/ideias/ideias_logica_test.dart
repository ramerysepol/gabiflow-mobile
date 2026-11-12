import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ideias/data/models/analise_motor.dart';
import 'package:gabiflow_mobile/features/ideias/data/models/ideia.dart';
import 'package:gabiflow_mobile/features/ideias/domain/ideia_filtros.dart';
import 'package:gabiflow_mobile/features/ideias/domain/ideia_form_logica.dart';
import 'package:gabiflow_mobile/features/ideias/domain/ideia_navegacao.dart';
import 'package:gabiflow_mobile/features/ideias/domain/ideia_vocabulario.dart';

Ideia _i(
  int id,
  String titulo,
  String status, {
  String esfera = 'municipal',
  String? selo,
}) => Ideia(
  id: id,
  titulo: titulo,
  esfera: esfera,
  status: status,
  seloRisco: selo,
);

void main() {
  group('Ideia.fromJson', () {
    test('lê contadores como texto e número, e voto nulo', () {
      final i = Ideia.fromJson({
        'id': '7',
        'titulo': 'Gratuidade',
        'esfera': 'estadual',
        'status': 'analisada',
        'votos_positivos': '3',
        'votos_negativos': 1,
        'meu_voto': -1,
        'projeto_lei_id': null,
        'selo_risco': 'verde',
        'created_at': '2026-11-01T12:00:00Z',
      });
      expect(i.id, 7);
      expect(i.votosPositivos, 3);
      expect(i.meuVoto, -1);
      expect(i.projetoLeiId, isNull);
      expect(i.criadoEm, isNotNull);
      expect(i.editavel, isTrue);
      expect(i.excluivel, isFalse);
    });
  });

  group('AnaliseMotor.fromJson', () {
    test('mapeia verificações, quórum e referências', () {
      final a = AnaliseMotor.fromJson({
        'selo': 'amarelo',
        'justificativa_selo': 'j',
        'recomendacao': 'ok',
        'mensagem_assessor': 'm',
        'tipo_recomendado': 'Indicacao',
        'convertido': true,
        'motivo_conversao': 'iniciativa do Executivo',
        'competencia': {
          'ok': true,
          'justificativa': 'c',
          'base_legal': 'CF 30',
        },
        'iniciativa': {'ok': false, 'justificativa': 'i'},
        'despesa': {'ok': true, 'justificativa': 'd', 'requer_fonte': true},
        'quorum': {'ok': true, 'descricao': 'maioria simples'},
        'referencias': ['CF art. 30'],
      });
      expect(a.iniciativa.ok, isFalse);
      expect(a.competencia.baseLegal, 'CF 30');
      expect(a.despesaRequerFonte, isTrue);
      expect(a.quorumDescricao, 'maioria simples');
      expect(a.referencias, ['CF art. 30']);
    });
  });

  group('filtros', () {
    final lista = [
      _i(1, 'Passe livre idosos', 'rascunho'),
      _i(
        2,
        'Praça acessível',
        'projeto_gerado',
        esfera: 'estadual',
        selo: 'verde',
      ),
      _i(3, 'Ciclovia', 'aprovada', selo: 'verde'),
    ];
    test('busca ignora caixa e status/esfera combinam', () {
      expect(
        filtrarIdeias(
          lista,
          const FiltrosIdeia(busca: 'PRAÇA'),
        ).map((e) => e.id),
        [2],
      );
      expect(
        filtrarIdeias(
          lista,
          const FiltrosIdeia(status: 'aprovada'),
        ).map((e) => e.id),
        [3],
      );
      expect(
        filtrarIdeias(
          lista,
          const FiltrosIdeia(esfera: 'municipal'),
        ).map((e) => e.id),
        [1, 3],
      );
    });
    test('resumo do pipeline', () {
      final r = resumirPipeline(lista);
      expect((r.total, r.analisadas, r.geradas, r.verdes), (3, 2, 1, 2));
    });
    test('contador de filtros ativos', () {
      expect(const FiltrosIdeia(status: 'x', esfera: 'y').ativos, 2);
      expect(const FiltrosIdeia(busca: 'a').ativos, 0);
    });
  });

  group('validarIdeia', () {
    const base = DadosIdeia(
      titulo: 'T',
      descricao: '',
      tema: '',
      esfera: 'municipal',
    );
    test('exige título', () {
      expect(
        validarIdeia(
          const DadosIdeia(
            titulo: ' ',
            descricao: '',
            tema: '',
            esfera: 'municipal',
          ),
        ),
        'Título obrigatório',
      );
    });
    test('analisar exige descrição', () {
      expect(validarIdeia(base), isNull);
      expect(validarIdeia(base, analisarDepois: true), isNotNull);
    });
    test('limites de tamanho', () {
      final longo = DadosIdeia(
        titulo: 'T',
        descricao: '',
        tema: 'x' * 101,
        esfera: 'municipal',
      );
      expect(validarIdeia(longo), contains('100'));
    });
    test('sugerir pede tema de 3 a 200 caracteres', () {
      expect(podeSugerir('ab'), isFalse);
      expect(podeSugerir('Saúde'), isTrue);
    });
  });

  group('motor e navegação', () {
    test('recomendação leve', () {
      expect(motorRecomendaLeve('Indicacao', null), isTrue);
      expect(motorRecomendaLeve('PL', 'bloquear'), isTrue);
      expect(motorRecomendaLeve('PL', 'prosseguir'), isFalse);
      expect(tipoLevePadrao('Requerimento'), 'Requerimento_Informacao');
      expect(tipoLevePadrao(null), 'Indicacao');
    });
    test('rota do novo projeto leva ideia_id e converte senado em federal', () {
      final u = Uri.parse(
        rotaNovoProjetoDaIdeia(
          id: 9,
          titulo: 'A & B',
          descricao: 'x',
          esfera: 'senado',
        ),
      );
      expect(u.path, '/home/projetos-lei/novo');
      expect(u.queryParameters, {
        'ideia_id': '9',
        'titulo': 'A & B',
        'descricao': 'x',
        'esfera': 'federal',
      });
      expect(
        rotaNovoProjetoDaIdeia(id: 1),
        '/home/projetos-lei/novo?ideia_id=1',
      );
    });
  });
}
