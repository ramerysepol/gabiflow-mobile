// Permissoes da gestao do WhatsApp. As mesmas chaves de lib/permissions.ts
// (web). `statistics` e `spending` ainda nao existem em core/auth/permissoes.dart.
import '../../../core/auth/permissoes.dart';

abstract final class PermissoesGestao {
  static const estatisticas = 'whatsapp:statistics';
  static const gastos = 'whatsapp:spending';
  static const campanhas = Permissoes.whatsappCampanhas;
  static const envioMassa = Permissoes.whatsappEnvioMassa;
  static const departamentos = 'whatsapp:departments';
  static const templates = Permissoes.whatsappTemplates;
  static const aprendizadoIa = 'whatsapp:ai_learning';
  static const integracoes = 'whatsapp:integrations';
  static const supervisor = 'whatsapp:supervisor';
  static const bot = 'settings:whatsapp_bot';
  static const credenciais = 'settings:whatsapp_credentials';
  static const canais = 'settings:channels';

  /// Qualquer uma destas abre o hub (a web usa a mesma regra, com mais itens
  /// que a segunda etapa vai acrescentar: departamentos, templates, bot...).
  static const hub = <String>[
    Permissoes.whatsappCentral,
    Permissoes.whatsappCampanhas,
    Permissoes.whatsappEnvioMassa,
    Permissoes.whatsappTemplates,
    estatisticas,
    gastos,
    departamentos,
    integracoes,
    aprendizadoIa,
    supervisor,
    bot,
    credenciais,
    canais,
    'settings:whatsapp',
    'settings:edit',
  ];
}
