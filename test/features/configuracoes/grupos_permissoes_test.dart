import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/grupos_permissoes.dart';

/// Chaves extraídas de lib/permissions.ts do servidor (11/11/2026). Se o
/// servidor ganhar permissão nova, acrescente aqui e em grupos_permissoes.dart.
const _chavesDoServidor = <String>[
  'audit:view',
  'documents:create',
  'documents:delete',
  'documents:edit',
  'documents:generate',
  'documents:list',
  'emendas:config',
  'emendas:create',
  'emendas:delete',
  'emendas:edit',
  'emendas:list',
  'finances:config',
  'finances:create',
  'finances:delete',
  'finances:edit',
  'finances:export',
  'finances:view',
  'ideas:create',
  'ideas:delete',
  'ideas:edit',
  'ideas:list',
  'legislativo:briefing',
  'legislativo:manage',
  'legislativo:view',
  'projects:create',
  'projects:delete',
  'projects:edit',
  'projects:list',
  'settings:appearance',
  'settings:channels',
  'settings:edit',
  'settings:expresso_saude_config',
  'settings:identity',
  'settings:label_templates',
  'settings:parliamentarian',
  'settings:qrcode',
  'settings:security',
  'settings:templates',
  'settings:view',
  'settings:whatsapp',
  'settings:whatsapp_bot',
  'settings:whatsapp_credentials',
  'settings:whatsapp_templates',
  'system:config',
  'whatsapp:ai_learning',
  'whatsapp:bulk_send',
  'whatsapp:campaigns',
  'whatsapp:central',
  'whatsapp:departments',
  'whatsapp:integrations',
  'whatsapp:spending',
  'whatsapp:statistics',
  'whatsapp:supervisor',
  'whatsapp:templates',
];

void main() {
  final ids = [
    for (final g in gruposPermissoes)
      for (final i in g.itens) i.id,
  ];

  test('a tela de Segurança lista todas as permissões do servidor', () {
    final faltando = _chavesDoServidor.where((c) => !ids.contains(c)).toList();
    expect(faltando, isEmpty);
  });

  test('inclui as permissões novas de 2026 com grupo e rótulo', () {
    for (final c in [
      'emendas:config',
      'finances:config',
      'legislativo:manage',
    ]) {
      expect(ids, contains(c));
    }
    expect(
      gruposPermissoes.map((g) => g.nome),
      containsAll(['Emendas Parlamentares', 'Acompanhamento Legislativo']),
    );
  });

  test('sem chave repetida e sem rótulo vazio', () {
    expect(ids.toSet().length, ids.length);
    expect(
      [
        for (final g in gruposPermissoes)
          for (final i in g.itens) i.rotulo,
      ].where((r) => r.trim().isEmpty),
      isEmpty,
    );
  });
}
