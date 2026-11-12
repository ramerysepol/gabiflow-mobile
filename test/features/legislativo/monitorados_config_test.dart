import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/casa_config_model.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/monitorado_model.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/configuracao_logica.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/monitorados_logica.dart';

void main() {
  group('emendas', () {
    test('filtros viram query', () {
      const f = FiltrosEmendas(
        autor: ' Alice ',
        ano: 2025,
        origem: OrigemEmenda.terceiros,
      );
      expect(f.ativos, 3);
      final q = f.toQuery();
      expect(q['autor'], 'Alice');
      expect(q['ano'], 2025);
      expect(q['do_parlamentar'], '0');
      expect(
        const FiltrosEmendas().toQuery().containsKey('do_parlamentar'),
        false,
      );
      expect(queryDoParlamentar(OrigemEmenda.parlamentar), '1');
    });

    test('anos e proporcao', () {
      expect(opcoesAnoEmendas([2024, 2026], 2020), [2026, 2024, 2020]);
      expect(opcoesAnoEmendas([], null, hoje: 2026), [2026, 2025, 2024]);
      expect(proporcaoAutor(1, 100), 0.03);
      expect(proporcaoAutor(50, 100), 0.5);
      expect(proporcaoAutor(5, 0), 0.03);
    });
  });

  group('monitorados', () {
    test('termos e validacao', () {
      expect(adicionarTermo(['saude'], 'Saude'), ['saude']);
      expect(adicionarTermo(['saude'], 'a'), ['saude']);
      expect(adicionarTermo([], ' escola '), ['escola']);
      expect(
        validarMonitorado(tipo: 'tema', nome: 'Saúde', termos: []),
        isNotNull,
      );
      expect(
        validarMonitorado(tipo: 'parlamentar', nome: 'A', termos: []),
        isNotNull,
      );
      expect(
        validarMonitorado(tipo: 'parlamentar', nome: 'Ana', termos: []),
        isNull,
      );
    });

    test('corpos', () {
      final n = corpoNovoMonitorado(
        tipo: 'tema',
        nome: ' Saúde ',
        idExterno: '9',
        termos: ['sus'],
      );
      expect(n['idExterno'], isNull);
      expect(n['termos'], ['sus']);
      final e = corpoEdicaoMonitorado(
        tipo: 'parlamentar',
        nome: 'Ana',
        idExterno: '7',
      );
      expect(e.containsKey('tipo'), false);
      expect(e['idExterno'], '7');
    });

    test('separa ativos por tipo e detecta sem id', () {
      final l = [
        Monitorado.fromJson({'id': 1, 'tipo': 'parlamentar', 'nome': 'A'}),
        Monitorado.fromJson({'id': 2, 'tipo': 'tema', 'nome': 'T'}),
        Monitorado.fromJson({
          'id': 3,
          'tipo': 'tema',
          'nome': 'X',
          'ativo': false,
        }),
      ];
      final g = separarMonitorados(l);
      expect(g.parlamentares.length, 1);
      expect(g.temas.length, 1);
      expect(l.first.semIdNaFonte, isTrue);
    });
  });

  group('configuracao', () {
    test('anos', () {
      expect(alternarAno([2026, 2025], 2025), [2026]);
      expect(alternarAno([2026], 2024), [2026, 2024]);
      expect(anoManualValido('1989'), isNull);
      expect(anoManualValido('2010'), 2010);
      expect(anosDisponiveis([2000], hoje: 2026).first, 2026);
      expect(anosDisponiveis([2000], hoje: 2026).last, 2000);
      expect(limitarAntecedencia('500'), 168);
      expect(limitarAntecedencia(''), 1);
    });

    test('rascunho da casa', () {
      const casa = Casa(esfera: 'municipal', fonte: 'manual');
      var r = RascunhoCasa.de(casa);
      expect(r.diferenteDe(casa), isFalse);
      r = r.comEsfera('federal');
      expect(r.fonte, 'camara_federal');
      r = r.comFonte('sapl').copyWith(urlBase: () => 'https://s.x');
      expect(r.precisaUrl, isTrue);
      expect(r.toCorpo()['receitaHtml'], isNull);
      expect(validarRascunhoCasa(r), isNull);
      expect(validarRascunhoCasa(r.copyWith(urlBase: () => '')), isNotNull);
      final manual = r.comFonte('manual').copyWith(idParlamentar: () => '5');
      expect(manual.toCorpo()['idParlamentarExterno'], isNull);
    });

    test('sugestao zera parlamentar se a fonte mudou', () {
      final r = RascunhoCasa.de(
        const Casa(
          esfera: 'estadual',
          fonte: 'manual',
          idParlamentarExterno: '1',
        ),
      );
      final s = r.comSugestao(
        'estadual',
        const SugestaoFonte(fonte: 'portal_html', receitaHtml: 'alba'),
      );
      expect(s.fonte, 'portal_html');
      expect(s.idParlamentar, isNull);
      expect(s.receitaHtml, 'alba');
    });

    test('corpo da config descarta bandeira sem tema e compara', () {
      const c = ConfigLegislativo(
        bandeiras: [
          Bandeira(tema: 'x'),
          Bandeira(tema: 'Saúde', descricao: ' '),
        ],
        anos: [2026],
      );
      final corpo = corpoConfig(c);
      expect((corpo['bandeiras'] as List).length, 1);
      expect(c == c.copyWith(), isTrue);
      expect(c == c.copyWith(alertaPush: false), isFalse);
      final lido = ConfigLegislativo.fromJson({
        'alertas': {
          'push': false,
          'tipos': ['pauta'],
        },
        'briefing': {'antecedenciaHoras': 12},
        'sync': {
          'anos': [2025],
        },
      });
      expect(lido.alertaPush, isFalse);
      expect(lido.antecedenciaHoras, 12);
      expect(lido.anos, [2025]);
    });
  });
}
