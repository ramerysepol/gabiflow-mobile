import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/auth/permissoes.dart';
import 'package:gabiflow_mobile/features/home/domain/atalhos_modulos.dart';

List<String> _ids(List<String> perms, [Map<String, bool>? features]) =>
    secoesVisiveis(
      permissoesDoUsuario: perms,
      features: features,
    ).expand((s) => s.itens).map((a) => a.id).toList();

void main() {
  test('secoes na ordem e com os nomes do menu web', () {
    expect(catalogoAtalhos.map((s) => s.titulo), [
      'PRINCIPAL',
      'COMUNICAÇÃO',
      'ANÁLISE',
      'ADMINISTRAÇÃO',
    ]);
  });

  test('sem permissao nada aparece', () {
    expect(_ids(const []), isEmpty);
  });

  test('curinga * libera tudo', () {
    final todos = catalogoAtalhos.expand((s) => s.itens).length;
    expect(_ids(const ['*']).length, todos);
  });

  test('item aparece so com a permissao do menu web', () {
    expect(_ids([Permissoes.ideiasListar]), ['ideias', 'proposicoes']);
    expect(_ids([Permissoes.projetosListar]), ['projetos_lei']);
    expect(_ids([Permissoes.whatsappSupervisor]), ['supervisor']);
    expect(_ids([Permissoes.auditoriaVer]), ['auditoria']);
  });

  test('WhatsApp: central ou settings:whatsapp abrem a gestao', () {
    expect(_ids([Permissoes.whatsappConfig]), ['whatsapp_gestao']);
    expect(_ids([Permissoes.whatsappCentral]), [
      'atendimento',
      'whatsapp_gestao',
    ]);
  });

  test('flag de modulo desligada esconde mesmo com permissao', () {
    final perms = [Permissoes.emendasListar, Permissoes.financasVer];
    expect(_ids(perms), ['emendas', 'financas']);
    expect(_ids(perms, {'emendas': false}), ['financas']);
    expect(_ids(perms, {'financeiro': false}), ['emendas']);
    expect(_ids([Permissoes.documentosListar], {'documents': false}), isEmpty);
  });

  test('secao sem itens visiveis some', () {
    final s = secoesVisiveis(
      permissoesDoUsuario: [Permissoes.usuariosListar],
      features: null,
    );
    expect(s.map((e) => e.titulo), ['ADMINISTRAÇÃO']);
  });
}
