import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/erro_api.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_extras.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/data/models/opcao_cadastro_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/opcoes_logica.dart';

DemandaOpcoes _opcoes({List<EspecialidadeCatalogo>? catalogo}) => DemandaOpcoes(
  especialidades: const ['Cardiologia', 'Ortopedia'],
  especialidadesCatalogo: catalogo,
  orgaos: const [
    DemandaOrgao(id: 1, nome: 'Zeladoria'),
    DemandaOrgao(id: 2, nome: 'Ambiental'),
  ],
);

void main() {
  group('permissão de editar cadastros (lápis)', () {
    test('demands:edit ou settings:edit liberam', () {
      expect(podeEditarCadastros(['demands:edit']), isTrue);
      expect(podeEditarCadastros(['settings:edit']), isTrue);
      expect(podeEditarCadastros(['*']), isTrue);
    });
    test('quem só cria demanda cadastra, mas não edita', () {
      expect(podeEditarCadastros(['demands:create', 'demands:list']), isFalse);
      expect(podeEditarCadastros(const []), isFalse);
    });
  });

  group('compatibilidade servidor antigo/novo', () {
    test(
      'sem especialidadesCatalogo: edição de especialidade indisponível',
      () {
        final o = DemandaOpcoes.fromJson({
          'especialidades': ['Cardiologia'],
        });
        expect(o.especialidadesCatalogo, isNull);
        expect(edicaoEspecialidadeDisponivel(o), isFalse);
        expect(o.especialidades, ['Cardiologia']);
      },
    );

    test('com catálogo: lê id/nome e ignora itens inválidos', () {
      final o = DemandaOpcoes.fromJson({
        'especialidades': ['Cardiologia'],
        'especialidadesCatalogo': [
          {'id': 'u-1', 'nome': 'Cardiologia'},
          {'nome': 'Sem id'},
          {'id': 'u-3'},
          'lixo',
        ],
      });
      expect(o.especialidadesCatalogo, hasLength(1));
      expect(idNoCatalogo(o.especialidadesCatalogo, 'Cardiologia'), 'u-1');
      expect(idNoCatalogo(o.especialidadesCatalogo, 'Legada'), isNull);
      expect(edicaoEspecialidadeDisponivel(o), isTrue);
    });

    test(
      'catálogo vazio (servidor novo, nada cadastrado) ainda permite editar',
      () {
        final o = DemandaOpcoes.fromJson({
          'especialidadesCatalogo': <dynamic>[],
        });
        expect(edicaoEspecialidadeDisponivel(o), isTrue);
      },
    );

    test('POST antigo devolve só o texto; novo devolve id e nova', () {
      final antigo = EspecialidadeCadastrada.ler('Neurologia', 'Neuro');
      expect(antigo.nome, 'Neurologia');
      expect(antigo.id, isNull);
      final mapaAntigo = EspecialidadeCadastrada.ler({'nome': 'Neuro'}, 'x');
      expect(mapaAntigo.id, isNull);
      final novo = EspecialidadeCadastrada.ler({
        'id': 'u-9',
        'nome': 'Neuro',
        'nova': true,
      }, 'x');
      expect(novo.id, 'u-9');
      expect(novo.nova, isTrue);
    });
  });

  group('lista atualizada na hora', () {
    test('especialidade cadastrada aparece nas opções e no catálogo', () {
      final o = comEspecialidadeNova(
        _opcoes(catalogo: const []),
        'u-5',
        'Angiologia',
      );
      expect(o.especialidades, ['Angiologia', 'Cardiologia', 'Ortopedia']);
      expect(idNoCatalogo(o.especialidadesCatalogo, 'Angiologia'), 'u-5');
    });

    test('servidor antigo (sem catálogo) continua sem catálogo', () {
      final o = comEspecialidadeNova(_opcoes(), null, 'Angiologia');
      expect(o.especialidades, contains('Angiologia'));
      expect(o.especialidadesCatalogo, isNull);
    });

    test('renomear troca o nome sem duplicar', () {
      final o = comEspecialidadeRenomeada(
        _opcoes(catalogo: const [EspecialidadeCatalogo('u-1', 'Cardiologia')]),
        'u-1',
        'Cardiologia',
        'Cardiologia Clínica',
      );
      expect(o.especialidades, ['Cardiologia Clínica', 'Ortopedia']);
      expect(o.especialidadesCatalogo!.single.nome, 'Cardiologia Clínica');
    });

    test('desativar remove das opções e do catálogo', () {
      final o = semEspecialidade(
        _opcoes(catalogo: const [EspecialidadeCatalogo('u-1', 'Cardiologia')]),
        'u-1',
        'Cardiologia',
      );
      expect(o.especialidades, ['Ortopedia']);
      expect(o.especialidadesCatalogo, isEmpty);
    });

    test(
      'órgão novo entra em ordem alfabética; renomeado substitui pelo id',
      () {
        var o = comOrgao(_opcoes(), const DemandaOrgao(id: 3, nome: 'Metrô'));
        expect(o.orgaos.map((x) => x.nome), [
          'Ambiental',
          'Metrô',
          'Zeladoria',
        ]);
        o = comOrgao(o, const DemandaOrgao(id: 1, nome: 'Zeladoria Urbana'));
        expect(o.orgaos, hasLength(3));
        expect(o.orgaos.last.nome, 'Zeladoria Urbana');
        expect(semOrgao(o, 3).orgaos.map((x) => x.id), [2, 1]);
      },
    );

    test('responsável novo entra na lista', () {
      final o = comResponsavel(
        const DemandaOpcoes(),
        const DemandaPessoa(id: 7, nome: 'Ana'),
      );
      expect(o.responsaveis.single.id, 7);
    });

    test('"Cadastradas agora": mais recente primeiro, sem repetir', () {
      expect(comNovaNoTopo(['a', 'b'], 'b'), ['b', 'a']);
      expect(comNovaNoTopo(['a'], 'c'), ['c', 'a']);
      expect(trocarChave(['a', 'b'], 'a', 'z'), ['z', 'b']);
    });
  });

  group('edição', () {
    test('valida nome de 2 a max caracteres', () {
      expect(validarNomeOpcao('a', 120), isNotNull);
      expect(validarNomeOpcao('  ab  ', 120), isNull);
      expect(validarNomeOpcao('x' * 121, 120), isNotNull);
      expect(limparTextoOpcao('  Pronto   Socorro '), 'Pronto Socorro');
    });

    test('mensagem informa demandas atualizadas só quando > 0', () {
      expect(
        mensagemRenomeado('Especialidade renomeada', 0),
        'Especialidade renomeada',
      );
      expect(
        mensagemRenomeado('Especialidade renomeada', 3),
        'Especialidade renomeada — 3 demanda(s) atualizada(s)',
      );
    });

    test('lê resposta do PATCH', () {
      final r = OpcaoEditada.fromJson({
        'id': 'u-1',
        'nome': 'Novo',
        'ativo': true,
        'nomeAnterior': 'Velho',
        'ativoAnterior': true,
        'demandasAtualizadas': 4,
      });
      expect(r.nomeAnterior, 'Velho');
      expect(r.demandasAtualizadas, 4);
    });
  });

  group('duplicidade (409)', () {
    test('lê details.existente do ErroApi 409', () {
      final e = CadastroExistente.doErro(
        const ErroApi(
          'Já existe',
          status: 409,
          codigo: 'CONFLICT',
          detalhes: {
            'existente': {'id': 'u-2', 'nome': 'Cardiologia', 'ativo': false},
          },
        ),
      );
      expect(e!.nome, 'Cardiologia');
      expect(e.ativo, isFalse);
      expect(e.id, 'u-2');
    });

    test('id nulo = texto livre legado; sem details ou outro erro = null', () {
      final legado = CadastroExistente.doErro(
        const ErroApi(
          'x',
          codigo: 'CONFLICT',
          detalhes: {
            'existente': {'id': null, 'nome': 'Legada', 'ativo': true},
          },
        ),
      );
      expect(legado!.id, isNull);
      expect(
        CadastroExistente.doErro(const ErroApi('x', codigo: 'CONFLICT')),
        isNull,
      );
      expect(
        CadastroExistente.doErro(const ErroApi('x', codigo: 'VALIDATION')),
        isNull,
      );
      expect(CadastroExistente.doErro(Exception('x')), isNull);
    });
  });

  group('paginação do seletor de munícipe', () {
    test('mescla a próxima página sem repetir', () {
      final r = mesclarPagina<int>([1, 2, 3], [3, 4], (x) => x);
      expect(r, [1, 2, 3, 4]);
    });
  });
}
