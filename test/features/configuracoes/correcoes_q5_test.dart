import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/configuracoes/data/erro_servidor.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/entradas_hub.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/etiqueta_modelo.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/papeis_carregados.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/permissoes_logica.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/permissoes_tipos.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/qrcode_modelos.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/regimentos_acesso.dart';

void main() {
  const base = ModeloEtiqueta(nome: 'X');

  group('etiqueta: fonte inteira e faixas do servidor', () {
    test('font_size vai como inteiro no corpo', () {
      final j = base.copiarCom(tamanhoFonte: 10).toJson();
      expect(j['font_size'], isA<int>());
      expect(j['font_size'], 10);
    });
    test('fonte decimal é recusada', () {
      expect(
        validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 10.5)),
        contains('inteiro'),
      );
    });
    test('faixas 4–72, colunas 1–20, linhas 1–100', () {
      expect(validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 4)), isNull);
      expect(validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 72)), isNull);
      expect(validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 3)), isNotNull);
      expect(
        validarModeloEtiqueta(base.copiarCom(tamanhoFonte: 73)),
        isNotNull,
      );
      expect(validarModeloEtiqueta(base.copiarCom(colunas: 21)), isNotNull);
      expect(validarModeloEtiqueta(base.copiarCom(linhas: 101)), isNotNull);
      expect(validarModeloEtiqueta(base.copiarCom(linhas: 100)), isNull);
    });
  });

  group('papéis', () {
    test('salvar papel com 0 permissões é bloqueado', () {
      expect(papeisSemPermissao({'assessor': {}}, ['assessor']), isNotNull);
      expect(
        papeisSemPermissao(
          {
            'assessor': {'a:b'},
          },
          ['assessor'],
        ),
        isNull,
      );
    });
    test('admin não pode perder users:edit nem settings:security', () {
      expect(travaPapelAdmin({'users:edit'}), contains('Gerenciar Segurança'));
      expect(
        travaPapelAdmin({'settings:security'}),
        contains('Editar Usuários'),
      );
      expect(travaPapelAdmin({'users:edit', 'settings:security'}), isNull);
      expect(travaPapelAdmin({'*'}), isNull);
    });
    test('alias parlamentar vale gestor (servidor antigo, sem aliases)', () {
      final p = PapeisCarregados({
        'gestor': {'a:b'},
      });
      expect(p.papelEfetivo('parlamentar'), 'gestor');
      expect(p.doPapel('parlamentar'), {'a:b'});
      expect(rotuloDoPapel('parlamentar'), rotuloDoPapel('gestor'));
    });
    test('aliases do servidor são usados', () {
      final p = PapeisCarregados({
        'chefe': {'x:y'},
      }, PapeisCarregados.lerAliases({'Vice': 'chefe'}));
      expect(p.doPapel('vice'), {'x:y'});
      expect(PapeisCarregados.lerAliases('lixo'), isEmpty);
    });
  });

  group('hub exige as duas chaves', () {
    final seg = entradasConfiguracoes.firstWhere(
      (e) => e.rota.endsWith('/seguranca'),
    );
    final etq = entradasConfiguracoes.firstWhere(
      (e) => e.rota.endsWith('/etiquetas'),
    );
    test('Segurança: users:edit + settings:security', () {
      expect(seg.liberadaPara(['users:edit']), isFalse);
      expect(seg.liberadaPara(['settings:security']), isFalse);
      expect(seg.liberadaPara(['users:edit', 'settings:security']), isTrue);
      expect(seg.liberadaPara(['*']), isTrue);
    });
    test('Etiquetas: usa a chave da página web', () {
      expect(etq.liberadaPara(['settings:templates']), isFalse);
      expect(
        etq.liberadaPara(['settings:templates', 'settings:label_templates']),
        isTrue,
      );
    });
  });

  test('regimentos: só admin/master enviam e excluem', () {
    expect(podeGerirRegimentos('admin'), isTrue);
    expect(podeGerirRegimentos('master'), isTrue);
    expect(podeGerirRegimentos('gestor'), isFalse);
    expect(podeGerirRegimentos(null), isFalse);
  });

  group('erros 5xx preservam o texto do servidor', () {
    test('objeto, texto JSON e bytes', () {
      expect(
        mensagemDoServidor({'error': 'Estrutura de IA não sincronizada'}),
        'Estrutura de IA não sincronizada',
      );
      expect(mensagemDoServidor('{"message":"Falhou X"}'), 'Falhou X');
      expect(mensagemDoServidor(utf8.encode('{"error":"Y"}')), 'Y');
    });
    test('HTML ou lixo viram nulo', () {
      expect(mensagemDoServidor('<html>502</html>'), isNull);
      expect(mensagemDoServidor({'error': '<b>x</b>'}), isNull);
      expect(mensagemDoServidor(null), isNull);
    });
    test('mensagemDeFalha usa o corpo do 503', () {
      final req = RequestOptions(path: '/x');
      final e = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 503,
          data: {
            'success': false,
            'error': 'Estrutura de IA ainda não sincronizada',
          },
        ),
      );
      expect(mensagemDeFalha(e), 'Estrutura de IA ainda não sincronizada');
    });
  });

  test('PDF do QR Code exige assinatura %PDF', () {
    expect(ehPdf(utf8.encode('%PDF-1.7 ...')), isTrue);
    expect(ehPdf(utf8.encode('<html>erro</html>')), isFalse);
    expect(ehPdf(const []), isFalse);
  });
}
