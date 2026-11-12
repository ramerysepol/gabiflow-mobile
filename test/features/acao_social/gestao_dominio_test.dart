import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/acao_social/data/models/acao_social_models.dart';
import 'package:gabiflow_mobile/features/acao_social/data/models/gestao_models.dart';
import 'package:gabiflow_mobile/features/acao_social/domain/categoria_especialidade.dart';
import 'package:gabiflow_mobile/features/acao_social/domain/evento_formulario.dart';
import 'package:gabiflow_mobile/features/acao_social/domain/exportacao_atendimentos.dart';
import 'package:gabiflow_mobile/features/acao_social/domain/filtro_atendimentos.dart';

void main() {
  group('slugTagEvento', () {
    test('remove acento, espacos e simbolos', () {
      expect(slugTagEvento('Ação Social 2026!'), 'acao-social-2026');
      expect(slugTagEvento('  --Mutirão--  '), 'mutirao');
      expect(slugTagEvento('###'), '');
    });
  });

  group('EventoFormulario', () {
    test('criacao valida exige nome, tag e alguma vaga', () {
      const base = EventoFormulario(nome: 'A', tag: 'a', vagas: {'x': 5});
      expect(base.validar(criacao: true), isNull);
      expect(
        const EventoFormulario(
          tag: 'a',
          vagas: {'x': 1},
        ).validar(criacao: true),
        isNotNull,
      );
      expect(
        const EventoFormulario(
          nome: 'A',
          tag: '!!',
          vagas: {'x': 1},
        ).validar(criacao: true),
        isNotNull,
      );
      expect(
        const EventoFormulario(
          nome: 'A',
          tag: 'a',
          vagas: {'x': 0},
        ).validar(criacao: true),
        isNotNull,
      );
      // edicao nao exige tag nem vagas
      expect(const EventoFormulario(nome: 'A').validar(criacao: false), isNull);
    });

    test('paraCriacao segue o contrato do POST /events', () {
      final j = EventoFormulario(
        nome: ' Mutirão ',
        tag: 'Mutirão 26',
        dataEvento: DateTime(2026, 11, 5),
        local: 'Praça',
        maxUso: 0,
        vagas: const {'clinico-geral': 10, 'dentista': 0},
      ).paraCriacao();
      expect(j['nome'], 'Mutirão');
      expect(j['tag'], 'mutirao-26');
      expect(j['data_evento'], '2026-11-05');
      expect(j['validade_dias'], 7);
      expect(j.containsKey('max_uso'), isFalse);
      expect(j.containsKey('descricao'), isFalse);
      expect(j['especialidades'], [
        {'slug': 'clinico-geral', 'total_vagas': 10},
      ]);
      expect(j['template_meta_name'], isNull);
    });

    test('paraEdicao: validade so se informada, limite vazio = 0', () {
      final j = const EventoFormulario(
        nome: 'X',
        vagas: {'a': 0, 'b': 3},
        templateMeta: 'tpl',
      ).paraEdicao();
      expect(j.containsKey('validade_dias'), isFalse);
      expect(j.containsKey('data_evento'), isFalse);
      expect(j['max_uso'], 0);
      expect(j['template_meta_language'], 'pt_BR');
      expect((j['especialidades'] as List).length, 2);
      final k = const EventoFormulario(
        nome: 'X',
        validadeDias: 10,
        maxUso: 50,
      ).paraEdicao();
      expect(k['validade_dias'], 10);
      expect(k['max_uso'], 50);
    });
  });

  group('categoria', () {
    test('token e rotulo', () {
      expect(tokenCategoria('Assistência Social'), 'assistencia-social');
      expect(tokenCategoria('  '), 'outros');
      expect(rotuloCategoria('odonto'), 'Odontologia');
      expect(rotuloCategoria('cabeleireiro-pro'), 'Cabeleireiro pro');
    });
  });

  group('exportacao', () {
    test('consulta com e sem especialidade', () {
      expect(
        consultaExportacao(
          eventoId: 'e1',
          especialidadeId: 's1',
          formato: FormatoExportacao.xlsx,
        ),
        {'evento_id': 'e1', 'especialidade_id': 's1', 'format': 'xlsx'},
      );
      expect(
        consultaExportacao(eventoId: 'e1', formato: FormatoExportacao.csv),
        {'evento_id': 'e1', 'format': 'csv'},
      );
    });
  });

  group('filtrarPacientes', () {
    const lista = [
      PacienteAtendimentos(
        eleitorId: 1,
        nome: 'Maria Silva',
        telefone: '5571991305616',
        atendimentos: [],
      ),
      PacienteAtendimentos(
        eleitorId: 2,
        nome: 'João Souza',
        telefone: '71988887777',
        atendimentos: [],
      ),
    ];
    test('por nome, telefone formatado e vazio', () {
      expect(filtrarPacientes(lista, 'maria').single.eleitorId, 1);
      expect(filtrarPacientes(lista, '(71) 98888').single.eleitorId, 2);
      expect(filtrarPacientes(lista, '  '), hasLength(2));
      expect(filtrarPacientes(lista, 'zzz'), isEmpty);
    });
  });

  group('modelos de gestao', () {
    test('EspecialidadeCatalogo e EventoQrConfig', () {
      final e = EspecialidadeCatalogo.fromJson({
        'id': 'i',
        'nome': 'N',
        'slug': 's',
        'categoria': null,
        'ativo': false,
        'ordem': '3',
      });
      expect(e.categoria, 'outros');
      expect(e.ativo, isFalse);
      expect(e.ordem, 3);
      final q = EventoQrConfig.fromJson({
        'registration_url': 'https://x/y',
        'qrcode_expires_at': '2000-01-01T00:00:00Z',
        'qrcode_max_usage': 10,
      });
      expect(q.expirado, isTrue);
      expect(q.maxUso, 10);
    });

    test('TemplateMeta filtra aprovados UTILITY com no maximo 1 variavel', () {
      Map<String, dynamic> t(String n, String st, String cat, String texto) => {
        'name': n,
        'language': 'pt_BR',
        'status': st,
        'category': cat,
        'components': [
          {'type': 'BODY', 'text': texto},
        ],
      };
      final r = TemplateMeta.deRespostaJson([
        t('ok', 'APPROVED', 'UTILITY', 'Oi {{1}}'),
        t('duas', 'APPROVED', 'UTILITY', '{{1}} {{2}}'),
        t('mkt', 'APPROVED', 'MARKETING', 'x'),
        t('pend', 'PENDING', 'UTILITY', 'x'),
      ]);
      expect(r.map((e) => e.nome), ['ok']);
      expect(TemplateMeta.deRespostaJson(null), isEmpty);
    });
  });
}
