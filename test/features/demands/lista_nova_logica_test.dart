import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_model.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_extras.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/lista_logica.dart';
import 'package:gabiflow_mobile/features/demands/domain/nova_logica.dart';
import 'package:gabiflow_mobile/features/demands/presentation/widgets/nova_demanda_form.dart';

DemandaResumo _item(Map<String, dynamic> extra) =>
    DemandaResumo.fromJson({'id': 1, 'titulo': 'Tapa-buraco', ...extra});

void main() {
  group('cartão da lista', () {
    test('munícipe · bairro', () {
      final d = _item({
        'municipe': {'id': 2, 'nome': 'João', 'bairro': 'Stella Maris'},
      });
      expect(linhaMunicipe(d), 'João · Stella Maris');
      expect(linhaMunicipe(_item({})), isNull);
    });

    test('pedido: uma linha só quando o servidor manda o texto', () {
      expect(linhaPedido(_item({})), isNull);
      expect(
        linhaPedido(_item({'descricao': 'Buracos\n  na   via'})),
        'Buracos na via',
      );
    });

    test('responsável curto e destaque de prioridade', () {
      expect(
        responsavelCurto(
          _item({
            'responsavel': {'id': 1, 'nome': 'Iremar Dourado'},
          }),
        ),
        'Iremar',
      );
      expect(responsavelCurto(_item({})), isNull);
      expect(prioridadeEmDestaque('urgente'), isTrue);
      expect(prioridadeEmDestaque('media'), isFalse);
    });
  });

  group('nova demanda', () {
    test('resumo dos padrões', () {
      expect(
        resumoMaisDetalhes(prioridade: 'media', canal: 'presencial'),
        'Prioridade média · Presencial · Sem órgão · Prazo padrão',
      );
      expect(
        resumoMaisDetalhes(
          prioridade: 'alta',
          canal: 'presencial',
          orgao: const DemandaOrgao(id: 1, nome: 'Prefeitura'),
          prazoManual: DateTime(2026, 12, 7),
        ),
        'Prioridade alta · Presencial · Prefeitura · Prazo 07/12',
      );
    });

    const sugestao = DemandaSugestaoIa(
      titulo: 'Cirurgia de catarata',
      resumo: 'Resumo gerado pela IA.',
      area: 'saude',
      prioridade: 'alta',
      orgaoSugerido: DemandaOrgao(id: 3, nome: 'Secretaria de Saúde'),
    );

    test('IA não sobrescreve o texto digitado, mas guarda o resumo', () {
      final f = NovaDemandaForm(canalInicial: 'presencial');
      f.descricao.text = 'Texto que eu digitei';
      f.aplicarSugestao(sugestao);
      expect(f.descricao.text, 'Texto que eu digitei');
      expect(f.titulo.text, 'Cirurgia de catarata');
      expect(f.area, 'saude');
      expect(f.prioridade, 'alta');
      expect(f.orgao?.id, 3);
      expect(f.resumoIa, 'Resumo gerado pela IA.');
      expect(f.ia, contains('titulo'));
      expect(f.ia, isNot(contains('descricao')));
      f.dispose();
    });

    test('com o campo vazio o resumo vira o pedido', () {
      final f = NovaDemandaForm(canalInicial: 'whatsapp');
      f.aplicarSugestao(sugestao);
      expect(f.descricao.text, 'Resumo gerado pela IA.');
      f.dispose();
    });

    test('corpo enviado continua com os campos de hoje', () {
      final f = NovaDemandaForm(canalInicial: 'presencial');
      f.titulo.text = 'T';
      f.descricao.text = 'Pedido';
      f.municipe = ConstituentModel.fromJson({'id': 5, 'name': 'Ana'});
      final c = f.corpo(conversationId: 8);
      expect(c['titulo'], 'T');
      expect(c['descricao'], 'Pedido');
      expect(c['eleitorId'], 5);
      expect(c['conversationId'], 8);
      expect(c['area'], 'geral');
      f.dispose();
    });
  });
}
