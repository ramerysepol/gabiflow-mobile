import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/detalhe_logica.dart';

import '_demanda_fabrica.dart';

void main() {
  group('acoesDaGrade', () {
    test('com tudo liberado segue a ordem do desenho', () {
      final a = acoesDaGrade(
        const PermissoesDetalhe(
          status: true,
          editar: true,
          documento: true,
          agendar: true,
        ),
      );
      expect(a.map((e) => e.rotulo), [
        'Atribuir',
        'Encaminhar ao órgão',
        'Retornar ao munícipe',
        'Gerar ofício',
        'Anexar',
        'Agendar',
      ]);
    });

    test('a grade se rearranja quando falta permissão', () {
      expect(
        acoesDaGrade(const PermissoesDetalhe(documento: true, agendar: true)),
        [AcaoDetalhe.gerarOficio, AcaoDetalhe.agendar],
      );
      expect(acoesDaGrade(const PermissoesDetalhe(status: true)), [
        AcaoDetalhe.atribuir,
        AcaoDetalhe.encaminhar,
        AcaoDetalhe.retornar,
      ]);
      expect(acoesDaGrade(const PermissoesDetalhe()), isEmpty);
    });
  });

  group('resumos', () {
    test('saúde', () {
      expect(
        resumoSaude(
          const DemandaSaude(
            tipoPedido: 'cirurgia',
            especialidade: 'Oftalmologia',
            urgenciaClinica: 'prioritaria',
          ),
        ),
        'Cirurgia · Oftalmologia · Prioritária',
      );
    });

    test('órgão e encaminhamentos', () {
      expect(resumoOrgao(demandaDeTeste()), 'Secretaria de Saúde');
      expect(resumoOrgao(demandaDeTeste(orgao: null)), 'Nenhum encaminhamento');
    });

    test('contagens no singular e no plural', () {
      expect(resumoDocumentos(1), '1 documento');
      expect(resumoDocumentos(3), '3 documentos');
      expect(resumoAnexos(0), 'Nenhum anexo');
      expect(resumoHistorico(5), '5 eventos');
    });

    test('linha do protocolo', () {
      expect(
        linhaProtocolo(demandaDeTeste()),
        'Protocolo 20261130000014 · Responsável: Iremar Dourado',
      );
    });
  });
}
