import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_filtros.dart';

void main() {
  group('DemandaFiltros.toQuery', () {
    test('padrão envia só a ordem', () {
      expect(const DemandaFiltros().toQuery(), {'ordem': 'prazo'});
    });

    test('monta todos os filtros', () {
      const f = DemandaFiltros(
        status: 'aberta',
        prioridades: ['alta', 'urgente'],
        area: 'saude',
        responsavel: 'nenhum',
        orgaoId: 7,
        bairro: 'Centro',
        canal: 'whatsapp',
        tag: 'vip',
        atrasadas: true,
        busca: ' maria ',
        ordem: '-createdAt',
      );
      final q = f.toQuery();
      expect(q['prioridade'], ['alta', 'urgente']);
      expect(q['responsavel'], 'nenhum');
      expect(q['orgao'], 7);
      expect(q['bairro'], 'Centro');
      expect(q['canal'], 'whatsapp');
      expect(q['tag'], 'vip');
      expect(q['atrasadas'], 1);
      expect(q['q'], 'maria');
      expect(q['ordem'], '-createdAt');
      expect(q.containsKey('venceHoje'), isFalse);
    });
  });

  group('contagem de ativos', () {
    test('ignora status, busca e ordem', () {
      const f = DemandaFiltros(
        status: 'aberta',
        busca: 'x',
        ordem: 'prioridade',
      );
      expect(f.ativos, 0);
    });

    test('prioridades múltiplas contam uma vez', () {
      expect(
        const DemandaFiltros(
          prioridades: ['alta', 'baixa'],
          responsavel: 'me',
          orgaoId: 1,
          tag: 'a',
        ).ativos,
        4,
      );
    });
  });

  group('copyWith', () {
    test('minhas liga e desliga responsavel=me', () {
      final a = const DemandaFiltros().copyWith(minhas: true);
      expect(a.responsavel, 'me');
      expect(a.minhas, isTrue);
      expect(a.copyWith(minhas: false).responsavel, isNull);
    });

    test('prioridade única substitui a lista', () {
      final f = const DemandaFiltros(
        prioridades: ['baixa', 'alta'],
      ).copyWith(prioridade: () => 'urgente');
      expect(f.prioridades, ['urgente']);
      expect(f.prioridade, 'urgente');
    });

    test('semRapidos mantém aba, busca e ordem', () {
      final f = const DemandaFiltros(
        status: 'aberta',
        busca: 'z',
        ordem: 'prioridade',
        area: 'saude',
        bairro: 'X',
      ).semRapidos();
      expect(f.status, 'aberta');
      expect(f.busca, 'z');
      expect(f.ordem, 'prioridade');
      expect(f.ativos, 0);
    });
  });

  group('filtros salvos', () {
    test('ida e volta preserva os filtros', () {
      const f = DemandaFiltros(
        prioridades: ['alta'],
        area: 'geral',
        responsavel: '12',
        responsavelNome: 'Ana',
        orgaoId: 3,
        orgaoNome: 'SMS',
        bairro: 'Pituba',
        canal: 'email',
        tag: 'x',
        venceHoje: true,
        ordem: '-prazo',
      );
      final volta = DemandaFiltros.deSalvo(f.toSalvo());
      expect(volta.toQuery(), f.toQuery());
      expect(volta.responsavelNome, 'Ana');
      expect(volta.orgaoNome, 'SMS');
    });

    test('lê filtro salvo pela web (strings soltas, ordem inválida)', () {
      final f = DemandaFiltros.deSalvo({
        'status': ['em_andamento', 'aberta'],
        'prioridade': 'alta,urgente',
        'orgao': '9',
        'atrasadas': 'true',
        'ordem': 'inexistente',
      });
      expect(f.status, 'em_andamento');
      expect(f.prioridades, ['alta', 'urgente']);
      expect(f.orgaoId, 9);
      expect(f.atrasadas, isTrue);
      expect(f.ordem, DemandaFiltros.ordemPadrao);
    });

    test('FiltroSalvo.fromJson', () {
      final s = FiltroSalvo.fromJson({
        'id': 5,
        'nome': 'Urgentes',
        'padrao': true,
        'filtros': {
          'prioridade': ['urgente'],
        },
      });
      expect(s.id, 5);
      expect(s.padrao, isTrue);
      expect(s.filtros.prioridades, ['urgente']);
    });
  });
}
