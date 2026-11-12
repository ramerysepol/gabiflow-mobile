import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_filters.dart';
import 'package:gabiflow_mobile/features/constituents/domain/busca_endereco.dart';
import 'package:gabiflow_mobile/features/constituents/domain/estatisticas_local.dart';
import 'package:gabiflow_mobile/features/constituents/domain/etiquetas_modelo.dart';
import 'package:gabiflow_mobile/features/constituents/domain/exportacao_opcoes.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtro_avancado.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtros_query.dart';
import 'package:gabiflow_mobile/features/constituents/domain/mapa_calculo.dart';
import 'package:gabiflow_mobile/features/constituents/domain/municipe_form_valores.dart';
import 'package:gabiflow_mobile/features/constituents/domain/payload_municipe.dart';

FiltroAvancado _f(
  String id,
  String campo,
  String op,
  String valor, [
  String logica = 'AND',
]) => FiltroAvancado(
  id: id,
  campo: campo,
  operador: op,
  valor: valor,
  logica: logica,
);

void main() {
  group('filtros avançados', () {
    test('ignora condição sem valor e tira o operador lógico da última', () {
      final json = montarFiltrosJson([
        _f('1', 'city', 'contains', 'salvador', 'OR'),
        _f('2', 'name', 'contains', '   '),
        _f('3', 'email', 'is_empty', '', 'AND'),
      ]);
      expect(json.length, 2);
      expect(json[0]['logicOperator'], 'OR');
      expect(json[1].containsKey('logicOperator'), isFalse);
      expect(json[1]['value'], '');
    });

    test('limita a 30 condições', () {
      final muitas = [
        for (var i = 0; i < 40; i++) _f('$i', 'name', 'contains', 'a'),
      ];
      expect(montarFiltrosJson(muitas).length, 30);
    });

    test('trocar de campo reinicia operador e valor', () {
      final f = _f('1', 'city', 'contains', 'x').comCampo('isVolunteer');
      expect(f.operador, 'equals');
      expect(f.valor, 'true');
      expect(_f('1', 'city', 'contains', 'x').comCampo('birthDate').valor, '');
    });

    test('lê o JSON dos filtros salvos e descreve a condição', () {
      final lista = lerFiltrosJson([
        {
          'id': 'a',
          'field': 'supportLevel',
          'operator': 'equals',
          'value': 'high',
          'logicOperator': 'OR',
        },
        {'foo': 1},
        {
          'field': 'createdAt',
          'operator': 'greater_or_equal',
          'value': '2026-01-05',
        },
      ]);
      expect(lista.length, 2);
      expect(lista[0].logica, 'OR');
      expect(lista[0].descricao(), 'Nível de apoio é igual a "Alto"');
      expect(lista[1].id, isNotEmpty);
      expect(lista[1].descricao(), contains('05/01/2026'));
    });

    test('campos e operadores do contrato', () {
      final bairro = campoFiltroPorNome('neighborhood')!;
      expect(bairro.operadores, containsAll(['contains', 'starts_with']));
      expect(campoFiltroPorNome('isVolunteer')!.operadores, ['equals']);
      expect(
        campoFiltroPorNome('tags')!.operadores.contains('starts_with'),
        isFalse,
      );
    });
  });

  group('parâmetros da lista com avançados e sorteio', () {
    test('envia advancedFilters em JSON e lotteryLine', () {
      final p = parametrosDaLista(
        filtros: ConstituentFilters(
          avancados: [_f('1', 'city', 'equals', 'Lauro de Freitas')],
          linhaSorteio: 59,
        ),
      );
      final lista = jsonDecode(p['advancedFilters'] as String) as List;
      expect(lista.single['field'], 'city');
      expect(p['lotteryLine'], 59);
    });

    test('sem avançados não manda o parâmetro', () {
      final p = parametrosDaLista(filtros: ConstituentFilters.vazios);
      expect(p.containsKey('advancedFilters'), isFalse);
      expect(p.containsKey('lotteryLine'), isFalse);
    });

    test('contadores e envio em massa consideram os novos filtros', () {
      final f = ConstituentFilters(
        avancados: [
          _f('1', 'name', 'contains', 'a'),
          _f('2', 'name', 'contains', ''),
        ],
        linhaSorteio: 3,
      );
      expect(f.quantidadeAtivos, 2);
      expect(f.compativelComEnvioEmMassa, isFalse);
      expect(ConstituentFilters.vazios.compativelComEnvioEmMassa, isTrue);
    });
  });

  group('exportação', () {
    test('converte filtros da lista para o formato web', () {
      final c = converterFiltrosParaWeb(
        ConstituentFilters(
          cidade: 'Salvador',
          nivelApoio: 'high',
          voluntarios: true,
          tags: const ['lider'],
          bairro: 'Pituba',
          aniversariantes: 'mes',
          avancados: [_f('1', 'name', 'contains', 'ana')],
        ),
        busca: ' maria ',
        hoje: DateTime(2026, 2, 10),
      );
      expect(c.simpleFilters['search'], 'maria');
      expect(c.simpleFilters['city'], 'Salvador');
      expect(c.simpleFilters['supportLevel'], 'high');
      expect(c.simpleFilters['isVolunteer'], true);
      expect(c.simpleFilters['tags'], ['lider']);
      expect(c.simpleFilters['birthdayFilter'], {
        'type': 'range',
        'startDate': '01/02',
        'endDate': '28/02',
      });
      expect(c.filters.length, 2);
      expect(c.filters.first['field'], 'neighborhood');
      expect(c.filters.first['logicOperator'], 'AND');
      expect(c.filters.last.containsKey('logicOperator'), isFalse);
      expect(c.avisos, isEmpty);
    });

    test('aniversário de hoje, por data e avisos', () {
      final hoje = converterFiltrosParaWeb(
        const ConstituentFilters(
          aniversariantes: 'hoje',
          whatsappBloqueado: true,
        ),
        hoje: DateTime(2026, 3, 5),
      );
      expect(hoje.simpleFilters['birthdayFilter'], {
        'type': 'single',
        'singleDate': '05/03',
      });
      expect(hoje.avisos.length, 1);
      final dia = converterFiltrosParaWeb(
        const ConstituentFilters(
          modoAniversario: ModoAniversario.dia,
          aniversarioDia: '10/12',
        ),
      );
      expect(dia.simpleFilters['birthdayFilter']['singleDate'], '10/12');
    });

    test('ordenação só asc/desc', () {
      final c = converterFiltrosParaWeb(
        const ConstituentFilters(ordenarPor: 'city', ordemDescendente: true),
      );
      expect(c.sortConfig, {'column': 'city', 'direction': 'desc'});
    });

    test('corpo do POST', () {
      final consulta = converterFiltrosParaWeb(ConstituentFilters.vazios);
      final csv = montarCorpoExportacao(
        opcoes: const OpcoesExportacao(removerTelefonesDuplicados: true),
        consulta: consulta,
        nomeArquivo: 'a.csv',
      );
      expect(csv['format'], 'csv');
      expect(csv['dedupePhone'], true);
      expect(csv['visibleColumns'], colunasExportacaoPadrao);
      expect(csv.containsKey('pdfOptions'), isFalse);
      final pdf = montarCorpoExportacao(
        opcoes: const OpcoesExportacao(
          formato: FormatoExportacao.pdf,
          tamanhoFonte: 30,
          paisagem: false,
          titulo: ' Lista ',
        ),
        consulta: consulta,
        nomeArquivo: 'a.pdf',
      );
      expect(pdf['pdfOptions'], {
        'orientation': 'portrait',
        'title': 'Lista',
        'font': 'helvetica',
        'fontSize': 16,
      });
    });

    test('nome do arquivo', () {
      final d = DateTime(2026, 11, 9);
      expect(
        nomeArquivoExportacao('', FormatoExportacao.csv, d),
        'municipes_2026-11-09.csv',
      );
      expect(
        nomeArquivoExportacao('lista/x.pdf', FormatoExportacao.xlsx, d),
        'lista_x.xlsx',
      );
    });
  });

  group('mapa', () {
    test('bbox com folga e limites', () {
      expect(
        formatarBbox(-13, -39, -12, -38, folga: 0),
        '-13.000000,-39.000000,-12.000000,-38.000000',
      );
      expect(
        formatarBbox(-89.9, -179.9, 89.9, 179.9),
        '-90.000000,-180.000000,90.000000,180.000000',
      );
    });

    test('parâmetros do mapa respeitam filtros e tiram paginação/ordem', () {
      final p = parametrosDoMapa(
        filtros: ConstituentFilters(
          cidade: 'Salvador',
          ordenarPor: 'name',
          linhaSorteio: 2,
          avancados: [_f('1', 'name', 'contains', 'a')],
        ),
        bbox: '1,2,3,4',
        limit: 99999,
      );
      expect(p['city'], 'Salvador');
      expect(p['bbox'], '1,2,3,4');
      expect(p['limit'], 5000);
      for (final k in ['page', 'sortBy', 'sortOrder', 'lotteryLine']) {
        expect(p.containsKey(k), isFalse);
      }
      expect(p.containsKey('advancedFilters'), isTrue);
    });

    test('descarta pontos sem coordenada válida', () {
      final r = RespostaMapa.fromJson({
        'pontos': [
          {'id': '1', 'nome': 'A', 'latitude': -12.9, 'longitude': '-38.5'},
          {'id': '2', 'nome': 'B', 'latitude': null, 'longitude': -38},
          {'id': '3', 'nome': 'C', 'latitude': 200, 'longitude': 0},
        ],
        'total': 3,
        'total_filtrado': 1,
        'truncado': true,
      });
      expect(r.pontos.length, 1);
      expect(r.pontos.single.longitude, -38.5);
      expect(r.truncado, isTrue);
    });

    test('cores da web', () {
      expect(corArgbDoNivel('high'), 0xFF4CAF50);
      expect(corArgbDoNivel('alto'), 0xFF4CAF50);
      expect(corArgbDoNivel('medium'), 0xFF2196F3);
      expect(corArgbDoNivel('low'), 0xFFFFC107);
      expect(corArgbDoNivel('opposed'), 0xFFF44336);
      expect(corArgbDoNivel('undecided'), 0xFF9E9E9E);
      expect(corArgbDoNivel(null), 0xFF9E9E9E);
    });

    test('agrupamento só acima do limite', () {
      final pontos = [
        for (var i = 0; i < 200; i++)
          PontoMapa(
            id: '$i',
            nome: 'n$i',
            latitude: -12.9 + (i % 10) * 0.0001,
            longitude: -38.5 + (i ~/ 10) * 0.0001,
          ),
      ];
      expect(agruparPontos(pontos.take(100).toList(), zoom: 10).length, 100);
      final g = agruparPontos(pontos, zoom: 8);
      expect(g.length, lessThan(200));
      expect(g.fold<int>(0, (a, x) => a + x.pontos.length), 200);
      expect(agruparPontos(pontos, zoom: 22).length, greaterThan(g.length));
    });
  });

  group('estatísticas e etiquetas', () {
    test('lê estados, trata nome nulo e ordena', () {
      final e = EstatisticaLocal.fromJson({
        'type': 'estados',
        'estados': [
          {'estado': 'SP', 'quantidade': '5'},
          {'estado': null, 'quantidade': '2'},
          {'estado': 'BA', 'quantidade': '40'},
        ],
      });
      expect(e.nivel, NivelEstatistica.estados);
      expect(e.itens.first.rotulo, 'BA');
      expect(e.itens.last.detalhavel, isFalse);
      expect(e.total, 47);
    });

    test('lê bairros e agrupa o resto do gráfico em Outros', () {
      final e = EstatisticaLocal.fromJson({
        'type': 'bairros',
        'cidade': 'X',
        'bairros': [
          for (var i = 1; i <= 12; i++) {'bairro': 'b$i', 'quantidade': '$i'},
        ],
      });
      expect(e.nivel, NivelEstatistica.bairros);
      final g = itensDoGrafico(e.itens);
      expect(g.length, 8);
      expect(g.last.rotulo, 'Outros');
      expect(g.fold<int>(0, (a, i) => a + i.quantidade), e.total);
    });

    test('só modelos de etiqueta ativos', () {
      final m = modelosAtivos([
        {'id': 1, 'name': 'A', 'active': true, 'columns': 3, 'rows': 10},
        {'id': 2, 'name': 'B', 'active': false},
        {'name': 'sem id'},
      ]);
      expect(m.map((e) => e.nome), ['A']);
      expect(m.single.porFolha, 30);
      expect(corpoEtiquetas([3, 1], '1'), {
        'constituentIds': [3, 1],
        'template': '1',
      });
    });
  });

  group('CEP, geocodificação e coordenadas', () {
    test('lê opencep', () {
      final e = EnderecoCep.deJson({
        'logradouro': 'Rua A',
        'bairro': '',
        'localidade': 'Salvador',
        'uf': 'ba',
      })!;
      expect(e.bairro, isNull);
      expect(e.uf, 'BA');
      expect(EnderecoCep.deJson({'erro': true}), isNull);
    });

    test('consultas da mais precisa à mais genérica', () {
      final q = consultasGeocodificacao(
        rua: 'Rua A',
        numero: '10',
        cidade: 'Salvador',
        uf: 'BA',
        cep: '40000-000',
      );
      expect(q.first, 'Rua A, 10, Salvador, BA, Brasil');
      expect(q.last, 'Salvador, BA, Brasil');
      expect(q.length, 4);
      expect(
        consultasGeocodificacao(
          rua: '',
          numero: '',
          cidade: '',
          uf: 'BA',
          cep: '',
        ),
        isEmpty,
      );
    });

    test('lê Nominatim', () {
      expect(
        lerCoordenadaNominatim([
          {'lat': '-12.9', 'lon': '-38.5'},
        ])!.lat,
        -12.9,
      );
      expect(lerCoordenadaNominatim([]), isNull);
      expect(
        lerCoordenadaNominatim([
          {'lat': 'x', 'lon': '1'},
        ]),
        isNull,
      );
    });

    test('latitude e longitude vão juntas e só se mudaram', () {
      const base = MunicipeFormValores(
        nome: 'A',
        latitude: -12.0,
        longitude: -38.0,
      );
      expect(montarPayloadEdicao(base, base), isEmpty);
      final p = montarPayloadEdicao(
        base,
        base.copyWith(latitude: -13.0, longitude: -39.0),
      );
      expect(p['latitude'], -13.0);
      expect(p['longitude'], -39.0);
      final c = montarPayloadCriacao(base);
      expect(c['latitude'], -12.0);
      expect(
        montarPayloadCriacao(
          const MunicipeFormValores(nome: 'B'),
        ).containsKey('latitude'),
        isFalse,
      );
    });
  });
}
