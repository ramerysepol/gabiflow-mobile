import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_filters.dart';
import 'package:gabiflow_mobile/features/constituents/data/models/constituent_model.dart';
import 'package:gabiflow_mobile/features/constituents/domain/agendar_visita.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtros_query.dart';
import 'package:gabiflow_mobile/features/constituents/domain/formatacao_municipe.dart';
import 'package:gabiflow_mobile/features/constituents/domain/genero_escolaridade.dart';
import 'package:gabiflow_mobile/features/constituents/domain/nivel_apoio.dart';
import 'package:gabiflow_mobile/features/constituents/domain/redes_sociais.dart';

void main() {
  group('nível de apoio', () {
    test('rótulos da web', () {
      expect(rotuloNivelApoio('high'), 'Alto Apoio');
      expect(rotuloNivelApoio('medium'), 'Apoio Médio');
      expect(rotuloNivelApoio('low'), 'Baixo Apoio');
      expect(rotuloNivelApoio('undecided'), 'Indeciso');
      expect(rotuloNivelApoio('opposed'), 'Oposição');
    });

    test('neutro e valores antigos ficam legíveis', () {
      expect(rotuloNivelApoio('neutro'), 'Neutro');
      expect(rotuloNivelApoio('alto'), 'Alto Apoio');
      expect(rotuloNivelApoio('medio'), 'Apoio Médio');
      expect(rotuloNivelApoio('baixo'), 'Baixo Apoio');
      expect(rotuloNivelApoio('qualquer'), 'qualquer');
      expect(rotuloNivelApoio(null), '');
    });

    test('formulário oferece o valor gravado fora da lista', () {
      expect(opcoesNivelApoioParaForm('high').length, 5);
      final com = opcoesNivelApoioParaForm('neutro');
      expect(com.length, 6);
      expect(com.last.valor, 'neutro');
    });
  });

  test('gênero e escolaridade', () {
    expect(rotuloGenero('Male'), 'Masculino');
    expect(rotuloGenero('F'), 'Feminino');
    expect(rotuloGenero('Não binário'), 'Não binário');
    expect(rotuloEscolaridade('medio_completo'), 'Médio Completo');
    expect(rotuloEscolaridade('pos_graduacao'), 'Pós-graduação');
  });

  test('redes sociais', () {
    expect(lerRedesSociais({'instagram': ' maria ', 'x': ''}), {
      'instagram': 'maria',
    });
    expect(
      linkRedeSocial('instagram', '@maria').toString(),
      'https://instagram.com/maria',
    );
    expect(linkRedeSocial('other', 'site.com').toString(), 'https://site.com');
  });

  test('idade e formatação', () {
    expect(idadeEm('1990-05-10', DateTime(2026, 5, 9)), 35);
    expect(idadeEm('1990-05-10T00:00:00.000Z', DateTime(2026, 5, 10)), 36);
    expect(rendaFormatada('1500.5'), 'R\$ 1.500,50');
    expect(formatarTelefone('71999990000'), '(71) 99999-0000');
  });

  group('parâmetros da lista', () {
    test('filtros vazios só levam paginação', () {
      final p = parametrosDaLista(filtros: ConstituentFilters.vazios);
      expect(p, {'page': 1, 'limit': 20});
    });

    test('nível de apoio vai como supportLevel', () {
      final p = parametrosDaLista(
        filtros: const ConstituentFilters(nivelApoio: 'high'),
        busca: ' ana ',
      );
      expect(p['supportLevel'], 'high');
      expect(p.containsKey('nivel_apoio'), isFalse);
      expect(p['search'], 'ana');
    });

    test('filtros da web', () {
      final p = parametrosDaLista(
        filtros: const ConstituentFilters(
          cidade: 'salvador',
          estado: 'BA',
          bairro: 'Pituba',
          voluntarios: true,
          apenasCelularValido: true,
          representanteId: 7,
          tags: ['a', 'b'],
          whatsappBloqueado: false,
          ordenarPor: 'name',
          ordemDescendente: true,
        ),
      );
      expect(p['city'], 'salvador');
      expect(p['state'], 'BA');
      expect(p['bairro'], 'Pituba');
      expect(p['isVolunteer'], 'true');
      expect(p['onlyValidMobile'], 'true');
      expect(p['representanteId'], 7);
      expect(p['tags'], 'a,b');
      expect(p['whatsappBloqueado'], 'false');
      expect(p['sortBy'], 'name');
      expect(p['sortOrder'], 'desc');
    });

    test('aniversário por dia e por intervalo', () {
      final dia = parametrosDaLista(
        filtros: const ConstituentFilters(
          modoAniversario: ModoAniversario.dia,
          aniversarioDia: '5/3',
        ),
      );
      expect(dia['birthdayType'], 'single');
      expect(dia['birthdayDate'], '05/03');

      final faixa = parametrosDaLista(
        filtros: const ConstituentFilters(
          modoAniversario: ModoAniversario.intervalo,
          aniversarioDe: '01/03',
          aniversarioAte: '31/03',
        ),
      );
      expect(faixa['birthdayType'], 'range');
      expect(faixa['birthdayStartDate'], '01/03');
      expect(faixa['birthdayEndDate'], '31/03');

      // Intervalo incompleto não é enviado.
      final meio = parametrosDaLista(
        filtros: const ConstituentFilters(
          modoAniversario: ModoAniversario.intervalo,
          aniversarioDe: '01/03',
        ),
      );
      expect(meio.containsKey('birthdayType'), isFalse);
    });

    test('dia/mês inválido', () {
      expect(normalizarDiaMes('31/02'), isNull);
      expect(normalizarDiaMes('29/02'), '29/02');
      expect(normalizarDiaMes('13/13'), isNull);
      expect(normalizarDiaMes('0503'), '05/03');
    });

    test('compatibilidade com o envio em massa legado', () {
      expect(
        const ConstituentFilters(
          nivelApoio: 'high',
          tags: ['a'],
        ).compativelComEnvioEmMassa,
        isFalse, // nível de apoio: o legado ignora o valor e enviaria a todos
      );
      expect(
        const ConstituentFilters(tags: ['a', 'b']).compativelComEnvioEmMassa,
        isFalse,
      );
      expect(
        const ConstituentFilters(voluntarios: true).compativelComEnvioEmMassa,
        isFalse,
      );
      expect(
        const ConstituentFilters(
          aniversariantes: 'hoje',
        ).compativelComEnvioEmMassa,
        isTrue,
      );
    });

    test('copyWith limpa e mantém', () {
      const f = ConstituentFilters(cidade: 'x', estado: 'BA');
      final g = f.copyWith(cidade: null);
      expect(g.cidade, isNull);
      expect(g.estado, 'BA');
      expect(f.copyWith(voluntarios: true).cidade, 'x');
    });
  });

  group('agendar visita', () {
    test('evento como na web, com o munícipe em participants', () {
      final ini = DateTime.utc(2026, 11, 20, 14);
      final e = montarEventoVisita(
        nome: 'Maria',
        inicio: ini,
        fim: fimPadraoVisita(ini),
        cidade: 'Salvador',
        telefone: '71999990000',
      );
      expect(e['titulo'], 'Visita ao constituinte Maria');
      expect(e['location'], 'Salvador');
      expect(e['start_date'], '2026-11-20T14:00:00.000Z');
      expect(e['end_date'], '2026-11-20T15:00:00.000Z');
      expect(e['participants'], [
        {'nome': 'Maria', 'telefone': '71999990000'},
      ]);
    });

    test('interação de visita', () {
      final i = montarInteracaoVisita('Maria', DateTime(2026, 11, 20, 14));
      expect(i['tipo'], 'visita');
      expect(i['descricao'], contains('Visita ao constituinte Maria'));
    });
  });

  test('modelo lê os campos novos da ficha', () {
    final m = ConstituentModel.fromJson({
      'id': 1,
      'nome': 'A',
      'origem': 'Site',
      'renda': '10.00',
      'contribuinte': true,
      'total_contribuicao': 12.5,
      'redes_sociais': {'facebook': 'a'},
      'interesses': ['x', ''],
      'representante': {
        'id': 3,
        'nome': 'R',
        'organizacao': 'Org',
        'cargo': 'Cargo',
      },
    });
    expect(m.origem, 'Site');
    expect(m.contribuinte, isTrue);
    expect(m.totalContribuicao, 12.5);
    expect(m.redesSociais, {'facebook': 'a'});
    expect(m.interesses, ['x']);
    expect(m.representante!.descricao, 'Org - Cargo');
  });
}
