import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/config_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/destinacao_detalhe_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/data/models/radar_completo_modelos.dart';
import 'package:gabiflow_mobile/features/emendas/domain/config_logica.dart';
import 'package:gabiflow_mobile/features/emendas/domain/publicacao_logica.dart';
import 'package:gabiflow_mobile/features/emendas/domain/radar_logica.dart';

LinhaRadar _l(String nome, {int votos = 10, int saude = 0}) => LinhaRadar(
  chave: nome,
  nome: nome,
  votos: votos,
  pctVotos: 1.5,
  destinado: 0,
  qtdDestinacoes: 0,
  areas: const ['saude', 'educacao'],
  demandasAbertas: 3,
  demandasSaude: saude,
  demandasSemEmenda: 2,
  rankVotos: 1,
);

void main() {
  group('radar', () {
    test('lê alertas com sugestão, linhas e resumo', () {
      final r = RadarCompleto.fromJson({
        'escopo': 'bairros',
        'parametros': {'ano': 2024, 'uf': 'BA', 'municipioNome': 'Salvador'},
        'linhas': [
          {
            'chave': 'a',
            'nome': 'Pituba',
            'votos': 1200,
            'pctVotos': '2.5',
            'destinado': '5000',
            'qtdDestinacoes': 1,
            'areas': ['saude'],
            'reaisPorVoto': 4.1,
            'demandasAbertas': 4,
            'demandasSaude': 1,
            'demandasSemEmenda': 3,
            'rankVotos': 1,
          },
        ],
        'alertas': [
          {
            'tipo': 'deserto_entrega',
            'chave': 'a',
            'titulo': 'T',
            'detalhe': 'D',
            'sugestao': 'Fazer X',
          },
          {
            'tipo': 'oportunidade',
            'chave': 'b',
            'titulo': 'T2',
            'detalhe': 'D2',
            'sugestao': null,
          },
        ],
        'resumo': {
          'locais': 10,
          'votosTotal': 99999,
          'destinadoTotal': '5000',
          'demandasAbertas': 7,
          'demandasNaoLocalizadas': 2,
        },
        'avisos': ['aviso'],
      });
      expect(r.alertas.first.sugestao, 'Fazer X');
      expect(r.alertas.last.sugestao, isNull);
      expect(r.linhas.single.reaisPorVoto, 4.1);
      expect(r.linhas.single.pctVotos, 2.5);
      expect(r.resumo.destinadoTotal, 5000);
      expect(subtituloRadar(r), contains('bairro de Salvador'));
      expect(subtituloRadar(r), contains('eleição 2024/BA'));
    });

    test('linhasVisiveis filtra sem acento e corta em 100', () {
      final todas = [
        for (var i = 0; i < 150; i++) _l('Local $i'),
        _l('São Marcos'),
      ];
      expect(linhasVisiveis(todas).length, limiteLinhasRadar);
      expect(linhasVisiveis(todas, busca: 'sao m').single.nome, 'São Marcos');
    });

    test('textos da linha', () {
      expect(textoDemandasAbertas(_l('x', saude: 2)), '3 (2 saúde)');
      expect(textoDemandasAbertas(_l('x')), '3');
      expect(textoAreas(_l('x')), 'Saúde, Educação');
      expect(inteiroBr(1234567), '1.234.567');
    });
  });

  group('config', () {
    ConfigEmendas base() => ConfigEmendas.fromJson({
      'autorNomeFonte': 'FULANO',
      'chaveConfigurada': true,
      'syncAutomatico': true,
      'avisarMunicipe': true,
      'mensagensAviso': {'indicada': 'Olá {{nome}}'},
      'prazosPadrao': [
        {
          'tipo': 'ldo',
          'descricao': 'LDO',
          'mes': 4,
          'dia': 15,
          'alertarDias': 20,
        },
      ],
      'textoPaginaPublica': 'Texto',
    });

    test('sem mexer, não há alteração; a chave digitada conta', () {
      final c = base();
      final r = RascunhoConfig(c);
      expect(configAlterada(c, r), isFalse);
      r.novaChave = '  ';
      expect(configAlterada(c, r), isFalse);
      r.novaChave = 'abc';
      expect(configAlterada(c, r), isTrue);
    });

    test('detecta mudança em mensagem, prazo e texto', () {
      final c = base();
      final r = RascunhoConfig(c)..mensagens['paga'] = 'novo';
      expect(configAlterada(c, r), isTrue);
      final r2 = RascunhoConfig(c)..prazos.first.dia = 16;
      expect(configAlterada(c, r2), isTrue);
      final r3 = RascunhoConfig(c)..textoPublico = 'Outro';
      expect(configAlterada(c, r3), isTrue);
    });

    test(
      'corpo: chave só quando digitada; vazios viram null; prazo sem descrição some',
      () {
        final r = RascunhoConfig(base())
          ..autor = '  '
          ..textoPublico = ''
          ..prazos.add(PrazoPadrao(descricao: '  '));
        var corpo = corpoConfig(r);
        expect(corpo.containsKey('portalTransparenciaChave'), isFalse);
        expect(corpo['autorNomeFonte'], isNull);
        expect(corpo['textoPaginaPublica'], isNull);
        expect((corpo['prazosPadrao'] as List).length, 1);
        r.novaChave = ' k123 ';
        corpo = corpoConfig(r);
        expect(corpo['portalTransparenciaChave'], 'k123');
      },
    );

    test('valida mês, dia e alerta dos prazos', () {
      final r = RascunhoConfig(base());
      expect(validarConfig(r), isNull);
      r.prazos.first.mes = 13;
      expect(validarConfig(r), isNotNull);
      r.prazos.first
        ..mes = 12
        ..dia = 0;
      expect(validarConfig(r), isNotNull);
      r.prazos.first
        ..dia = 31
        ..alertarDias = 400;
      expect(validarConfig(r), isNotNull);
    });

    test('importação: resumo e busca de candidato', () {
      final ok = ImportacaoEmendas.fromJson({
        'id': 1,
        'registrosLidos': 10,
        'destinacoesNovas': 2,
        'destinacoesAtualizadas': 3,
        'userId': 5,
      });
      expect(ok.manual, isTrue);
      expect(
        resumoImportacao(ok),
        contains('10 lidos · 2 novas · 3 atualizadas'),
      );
      final erro = ImportacaoEmendas.fromJson({
        'id': 2,
        'erro': 'chave inválida',
      });
      expect(resumoImportacao(erro), 'Importação com erro: chave inválida');
      expect(validarBuscaCandidato('ab'), isNotNull);
      expect(validarBuscaCandidato(' abc '), isNull);
    });
  });

  group('publicar e ofício', () {
    test('corpoPublicar só leva texto preenchido', () {
      expect(corpoPublicar(publica: true, titulo: ' ', descricao: ''), {
        'publica': true,
      });
      expect(corpoPublicar(publica: false, titulo: ' T ', descricao: 'D'), {
        'publica': false,
        'tituloPublico': 'T',
        'descricaoPublica': 'D',
      });
    });

    test('textoPublicoAlterado compara com o salvo (nulo = vazio)', () {
      expect(textoPublicoAlterado(titulo: '', descricao: ''), isFalse);
      expect(
        textoPublicoAlterado(titulo: 'A', descricao: '', tituloSalvo: 'A'),
        isFalse,
      );
      expect(
        textoPublicoAlterado(titulo: 'B', descricao: '', tituloSalvo: 'A'),
        isTrue,
      );
    });

    test('corpoOficio deixa de fora campos vazios', () {
      expect(corpoOficio(), isEmpty);
      expect(
        corpoOficio(
          destinatario: ' Sec. ',
          cargo: '',
          instrucoes: 'tom formal',
        ),
        {'destinatario': 'Sec.', 'instrucoes': 'tom formal'},
      );
      expect(textoOficioGerado('12/2026'), contains('nº 12/2026'));
      expect(textoOficioGerado(''), isNot(contains('nº')));
    });

    test('DestinacaoDetalhe lê os campos da página pública', () {
      final d = DestinacaoDetalhe.fromJson({
        'id': 1,
        'emendaId': 2,
        'emenda': <String, dynamic>{},
        'beneficiario': <String, dynamic>{},
        'datas': <String, dynamic>{},
        'tituloPublico': 'Título',
        'descricaoPublica': 'Desc',
        'slugPublico': 'ambulancia-1',
        'urlPublica': 'https://x/e/ambulancia-1',
        'publica': true,
      });
      expect(d.slugPublico, 'ambulancia-1');
      expect(d.urlPublica, startsWith('https://'));
      expect(d.base.publica, isTrue);
    });
  });
}
