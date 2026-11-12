import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/equipe/domain/auditoria_modelo.dart';
import 'package:gabiflow_mobile/features/equipe/domain/colaborador_filtros.dart';
import 'package:gabiflow_mobile/features/equipe/domain/colaborador_form_logica.dart';
import 'package:gabiflow_mobile/features/equipe/domain/colaborador_modelo.dart';
import 'package:gabiflow_mobile/features/equipe/domain/permissoes_equipe.dart';
import 'package:gabiflow_mobile/features/equipe/domain/usuario_form_logica.dart';
import 'package:gabiflow_mobile/features/equipe/domain/usuario_modelo.dart';

void main() {
  group('acesso a auditoria', () {
    test('exige papel e permissao', () {
      expect(podeVerAuditoria(papel: 'admin', temPermissao: true), isTrue);
      expect(podeVerAuditoria(papel: 'Gestor', temPermissao: true), isTrue);
      expect(podeVerAuditoria(papel: 'assessor', temPermissao: true), isTrue);
      expect(
        podeVerAuditoria(papel: 'secretaria', temPermissao: true),
        isFalse,
      );
      expect(podeVerAuditoria(papel: 'admin', temPermissao: false), isFalse);
      expect(podeVerAuditoria(papel: null, temPermissao: true), isFalse);
    });
  });

  group('usuarios', () {
    final todos = [
      const UsuarioEquipe(
        id: 1,
        nome: 'Ana Lima',
        email: 'ana@x.com',
        papel: 'admin',
      ),
      const UsuarioEquipe(
        id: 2,
        nome: 'Bruno',
        email: 'b@y.com',
        papel: 'assessor',
      ),
    ];
    test('filtra por papel e busca', () {
      expect(filtrarUsuarios(todos, papel: 'admin').single.id, 1);
      expect(filtrarUsuarios(todos, busca: 'Y.COM').single.id, 2);
      expect(filtrarUsuarios(todos).length, 2);
    });
    test('fromJson tolera id string e active nulo', () {
      final u = UsuarioEquipe.fromJson({
        'id': '7',
        'name': 'Z',
        'email': 'z@z.com',
        'role': 'gestor',
        'active': null,
      });
      expect(u.id, 7);
      expect(u.ativo, isNull);
      expect(u.inativo, isFalse);
      expect(u.paginaInicial, '/dashboard');
    });
    test('edicao: senha opcional, mas validada se preenchida', () {
      expect(
        validarEdicaoUsuario(
          nome: 'Ana',
          email: 'a@b.co',
          senha: '',
          confirmacao: '',
          papel: 'admin',
        ),
        isEmpty,
      );
      final e = validarEdicaoUsuario(
        nome: 'A',
        email: 'x',
        senha: '123',
        confirmacao: '1',
        papel: null,
      );
      expect(
        e.keys,
        containsAll(['nome', 'email', 'senha', 'confirmacao', 'papel']),
      );
    });
    test('corpo so inclui senha quando preenchida', () {
      final sem = montarCorpoEdicaoUsuario(
        nome: ' Ana ',
        email: 'A@B.co',
        papel: 'admin',
        paginaInicial: '/dashboard',
      );
      expect(sem.containsKey('password'), isFalse);
      expect(sem['email'], 'a@b.co');
      final com = montarCorpoEdicaoUsuario(
        nome: 'Ana',
        email: 'a@b.co',
        papel: 'admin',
        paginaInicial: '/dashboard',
        senha: 'segredo',
      );
      expect(com['password'], 'segredo');
    });
    test('mensagens de recusa do servidor', () {
      expect(
        mensagemRecusaUsuario(400, 'Você não pode excluir sua própria conta'),
        contains('sua própria conta'),
      );
      expect(
        mensagemRecusaUsuario(403, 'Permissão insuficiente para esta operação'),
        'Você não tem permissão para esta ação.',
      );
      expect(
        mensagemRecusaUsuario(404, 'Usuário não encontrado'),
        contains('Atualize'),
      );
      expect(mensagemRecusaUsuario(500, 'Falha'), 'Falha');
    });
  });

  group('colaboradores', () {
    test('fromJson le o formato camelCase do /api/people', () {
      final c = Colaborador.fromJson({
        'id': 3,
        'name': 'Maria',
        'phone': '(71) 99999-0000',
        'role': 'Liderança',
        'isAssessor': true,
        'userId': 9,
        'ativo': false,
        'dataNascimento': '1990-11-05',
        'diasParaAniversario': 0,
        'bairro': 'Pituba',
        'cidade': 'Salvador',
        'email': '',
      });
      expect(c.nome, 'Maria');
      expect(
        c.assessor && c.vinculadoUsuario && !c.ativo && c.aniversarioHoje,
        isTrue,
      );
      expect(c.email, isNull);
      expect(c.local, 'Pituba, Salvador');
    });
    test('filter-options', () {
      final o = OpcoesColaboradores.fromJson({
        'cidades': [
          {'nome': 'Salvador', 'total': 4},
        ],
        'roles': [
          {'nome': 'Assessor', 'total': 2},
        ],
        'aniversariantes': {'hoje': 1, 'semana': 3, 'mes': 5, 'proximos30': 6},
      });
      expect(o.cidades.single.total, 4);
      expect((o.aniversHoje, o.aniversSemana, o.aniversMes), (1, 3, 5));
    });
    test('query so leva filtros ativos', () {
      expect(const FiltrosColaborador().toQuery(), isEmpty);
      const f = FiltrosColaborador(
        busca: ' ana ',
        funcao: 'Assessor',
        status: 'ativo',
        aniversario: 'hoje',
        ordem: 'aniversario',
      );
      expect(f.toQuery(), {
        'search': 'ana',
        'role': 'Assessor',
        'status': 'ativo',
        'aniversario': 'hoje',
        'sort': 'aniversario',
      });
    });
    test('trocar cidade limpa bairro; aniversario ajusta ordem', () {
      const f = FiltrosColaborador(cidade: 'A', bairro: 'B');
      expect(f.copyWith(cidade: 'C').bairro, '');
      expect(f.copyWith(bairro: 'Z').bairro, 'Z');
      final g = const FiltrosColaborador().copyWith(aniversario: 'mes');
      expect(g.ordem, 'aniversario');
      expect(g.copyWith(aniversario: 'all').ordem, 'nome');
    });
    test('datas', () {
      expect(dataBrParaIso('05/11/1990'), '1990-11-05');
      expect(dataBrParaIso('31/02/1990'), isNull);
      expect(dataBrParaIso('1990-11-05'), isNull);
      expect(isoParaDataBr('1990-11-05'), '05/11/1990');
      expect(isoParaDataBr(null), '');
    });
    test('validacao e corpo', () {
      expect(
        validarColaborador(nome: 'A', email: 'x', funcao: '', nascimento: '99'),
        hasLength(4),
      );
      expect(
        validarColaborador(
          nome: 'Ana',
          email: '',
          funcao: 'Assessor',
          nascimento: '',
        ),
        isEmpty,
      );
      final corpo = montarCorpoColaborador(
        nome: ' Ana ',
        email: '',
        telefone: '',
        funcao: 'Assessor',
        organizacao: '',
        cargo: '',
        observacoes: '',
        assessor: true,
        ativo: true,
        regiao: '',
        abrangencia: '',
        nascimento: '05/11/1990',
        cep: '',
        endereco: '',
        numero: '',
        complemento: '',
        bairro: '',
        cidade: '',
        estado: 'BA',
        telefoneAdicional: '',
      );
      expect(corpo['name'], 'Ana');
      expect(corpo['dataNascimento'], '1990-11-05');
      expect(corpo.containsKey('isUser'), isFalse);
    });
    test('WhatsApp e aniversario', () {
      expect(telefoneParaWhatsapp('(71) 99999-0000'), '5571999990000');
      expect(telefoneParaWhatsapp('+55 71 3333-4444'), '557133334444');
      expect(telefoneParaWhatsapp(''), '');
      expect(textoAniversario(0), 'Hoje');
      expect(textoAniversario(1), 'Amanhã');
      expect(textoAniversario(5), 'em 5 dias');
    });
  });

  group('auditoria', () {
    test('pagina crua {data, pagination}', () {
      final p = PaginaAuditoria.fromJson({
        'data': [
          {
            'id': 1,
            'user_id': 2,
            'user_name': 'Ana',
            'acao': 'login',
            'entidade_tipo': 'auth',
            'created_at': '2026-11-10T12:00:00.000Z',
            'ip_address': '',
          },
        ],
        'pagination': {'total': 20, 'limit': 15, 'offset': 0, 'pages': 2},
      });
      expect(p.itens.single.usuarioNome, 'Ana');
      expect(p.itens.single.ip, isNull);
      expect(p.temMais, isTrue);
    });
    test('filtro monta query com periodo', () {
      final agora = DateTime(2026, 11, 11, 15);
      const f = FiltroAuditoria(
        acao: 'update',
        entidade: 'user',
        usuario: ' ana ',
        periodo: 'today',
      );
      final q = f.toQuery(agora: agora);
      expect(q['action'], 'update');
      expect(q['entityType'], 'user');
      expect(q['userId'], 'ana');
      expect(DateTime.parse(q['startDate']!).toLocal(), DateTime(2026, 11, 11));
      expect(const FiltroAuditoria().toQuery(), isEmpty);
      expect(f.ativos, 4);
    });
    test('rotulos e categorias', () {
      expect(rotuloAcao('create'), 'Criação');
      expect(rotuloEntidade('demand'), 'Demanda');
      expect(rotuloEntidade('xyz'), 'xyz');
      expect(categoriaAcao('delete'), 'exclusao');
      expect(categoriaAcao('login'), 'acesso');
      expect(categoriaAcao('???'), 'outra');
    });
    test('detalhes mascaram senha e token', () {
      final t = detalhesLegiveis(
        '{"name":"Ana","password":"abc","aninhado":{"access_token":"t"}}',
      );
      expect(t, contains('Ana'));
      expect(t, isNot(contains('abc')));
      expect(t, isNot(contains('"t"')));
      expect(detalhesLegiveis(null), '');
      expect(detalhesLegiveis('texto livre'), 'texto livre');
    });
  });
}
