import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/agenda/data/models/event_model.dart';
import 'package:gabiflow_mobile/features/agenda/domain/mensagens_erro_agenda.dart';
import 'package:gabiflow_mobile/features/agenda/domain/ordenacao_eventos.dart';
import 'package:gabiflow_mobile/features/agenda/domain/parametros_novo_evento.dart';
import 'package:gabiflow_mobile/features/agenda/domain/participantes_evento.dart';
import 'package:gabiflow_mobile/features/agenda/domain/vinculos_evento.dart';

EventModel _ev(String id, DateTime ini, [DateTime? fim]) => EventModel(
  id: id,
  titulo: 't$id',
  startDate: ini.toIso8601String(),
  endDate: fim?.toIso8601String(),
);

void main() {
  group('corpoVinculosEvento', () {
    test('criação: só entra o que tem valor', () {
      expect(corpoVinculosEvento(edicao: false), isEmpty);
      expect(corpoVinculosEvento(edicao: false, eleitorId: 7), {
        'eleitor_id': 7,
      });
      expect(corpoVinculosEvento(edicao: false, eleitorId: 7, demandaId: 3), {
        'eleitor_id': 7,
        'demanda_id': 3,
      });
    });

    test('edição inalterada: chaves ausentes', () {
      expect(
        corpoVinculosEvento(
          edicao: true,
          eleitorId: 7,
          eleitorIdOriginal: 7,
          demandaId: 3,
          demandaIdOriginal: 3,
        ),
        isEmpty,
      );
    });

    test('edição: valor novo vai, vazio vira null', () {
      final corpo = corpoVinculosEvento(
        edicao: true,
        eleitorId: 8,
        eleitorIdOriginal: 7,
        demandaId: null,
        demandaIdOriginal: 3,
      );
      expect(corpo, {'eleitor_id': 8, 'demanda_id': null});
      expect(corpo.containsKey('demanda_id'), isTrue);
    });

    test('edição: sem vínculo antes e depois não envia nada', () {
      expect(corpoVinculosEvento(edicao: true), isEmpty);
    });

    test('filtros da consulta', () {
      expect(consultaVinculosEvento(), isEmpty);
      expect(consultaVinculosEvento(eleitorId: 5), {'eleitor_id': 5});
      expect(consultaVinculosEvento(demandaId: 9), {'demanda_id': 9});
    });
  });

  group('ParametrosNovoEvento', () {
    test('lê todos os parâmetros', () {
      final p = ParametrosNovoEvento.deQuery({
        'eleitorId': '12',
        'eleitorNome': 'Maria da Silva',
        'demandaId': '4',
        'demandaTitulo': 'Asfalto',
        'titulo': 'Visita',
        'local': 'Rua A',
      });
      expect(p.eleitorId, 12);
      expect(p.eleitorNome, 'Maria da Silva');
      expect(p.demandaId, 4);
      expect(p.demandaTitulo, 'Asfalto');
      expect(p.titulo, 'Visita');
      expect(p.local, 'Rua A');
      expect(p.id, isNull);
    });

    test('ignora ids inválidos e nome sem id', () {
      final p = ParametrosNovoEvento.deQuery({
        'eleitorId': 'abc',
        'eleitorNome': 'Fulano',
        'demandaId': '0',
        'demandaTitulo': 'X',
        'titulo': '  ',
      });
      expect(p.eleitorId, isNull);
      expect(p.eleitorNome, isNull);
      expect(p.demandaId, isNull);
      expect(p.demandaTitulo, isNull);
      expect(p.titulo, isNull);
    });

    test('rota gerada volta igual ao ser lida', () {
      final rota = rotaNovoEvento(
        eleitorId: 3,
        eleitorNome: 'João & Cia',
        demandaId: 8,
        demandaTitulo: 'Poço 100%',
        titulo: 'Visita técnica',
      );
      final p = ParametrosNovoEvento.deQuery(Uri.parse(rota).queryParameters);
      expect(rota.startsWith('/home/agenda/new?'), isTrue);
      expect(p.eleitorNome, 'João & Cia');
      expect(p.demandaTitulo, 'Poço 100%');
      expect(p.titulo, 'Visita técnica');
      expect(rotaNovoEvento(), '/home/agenda/new');
    });
  });

  group('ordenarProximosEPassados', () {
    final agora = DateTime(2026, 11, 11, 12);
    test('próximos em ordem crescente, depois passados do mais recente', () {
      final lista = [
        _ev('antigo', DateTime(2026, 9, 1, 9)),
        _ev('longe', DateTime(2026, 12, 20, 9)),
        _ev('recente', DateTime(2026, 11, 1, 9)),
        _ev('perto', DateTime(2026, 11, 12, 9)),
        _ev('agora', DateTime(2026, 11, 11, 11), DateTime(2026, 11, 11, 13)),
      ];
      expect(ordenarProximosEPassados(lista, agora).map((e) => e.id), [
        'agora',
        'perto',
        'longe',
        'recente',
        'antigo',
      ]);
    });

    test('limita os passados', () {
      final lista = [
        for (var i = 1; i <= 8; i++) _ev('p$i', DateTime(2026, 10, i, 9)),
      ];
      expect(ordenarProximosEPassados(lista, agora).length, 5);
      expect(ordenarProximosEPassados(lista, agora).first.id, 'p8');
    });
  });

  group('participantes com id e confirmado', () {
    const ana = ParticipanteForm(
      idServidor: '10',
      nome: 'Ana',
      telefone: '7199',
      confirmado: true,
    );

    test('reenvia o id e o confirmado', () {
      expect(ana.paraCorpo(), {
        'id': 10,
        'nome': 'Ana',
        'telefone': '7199',
        'email': null, // existia vazio: null explícito limpa no servidor
        'confirmado': true,
      });
      const novo = ParticipanteForm(nome: 'Bia');
      expect(novo.paraCorpo(), {'nome': 'Bia', 'confirmado': false});
    });

    test('mudar só a confirmação conta como mudança', () {
      expect(participantesFormMudaram([ana], [ana]), isFalse);
      expect(
        participantesFormMudaram([ana], [ana.comConfirmado(false)]),
        isTrue,
      );
      expect(participantesFormMudaram([ana], const []), isTrue);
    });
  });

  group('EventModel e mensagens', () {
    test('lê os vínculos novos e tolera ausência/null', () {
      final e = EventModel.fromJson({
        'id': 1,
        'titulo': 'x',
        'start_date': '2026-11-11T10:00:00Z',
        'eleitor_id': 5,
        'eleitor_nome': 'Maria',
        'demanda_id': null,
        'participants': [
          {'id': 3, 'nome': 'Ana', 'confirmado': true},
        ],
      });
      expect(e.eleitorId, 5);
      expect(e.eleitorNome, 'Maria');
      expect(e.demandaId, isNull);
      expect(e.participants.single.confirmado, isTrue);
    });

    test('códigos de erro viram mensagem clara', () {
      expect(
        mensagemErroAgenda(Exception('LINK_NOT_FOUND: Munícipe não existe')),
        contains('não existem mais'),
      );
      expect(mensagemErroAgenda('INVALID_LINK: x'), contains('inválido'));
      expect(mensagemErroAgenda('INVALID_FILTER: x'), contains('filtrar'));
      expect(
        mensagemErroAgenda('INVALID_START_DATE: x'),
        contains('data de início'),
      );
      expect(mensagemErroAgenda('Algo específico'), 'Algo específico');
    });
  });
}
