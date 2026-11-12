/// Chaves de permissão usadas pelo hub de Configurações (iguais às da web,
/// lib/permissions.ts). Ainda não constam em lib/core/auth/permissoes.dart.
abstract final class PermissoesConfig {
  /// Hub web: item Segurança exige USERS_EDIT.
  static const usuariosEditar = 'users:edit';

  /// A própria página de Segurança exige SETTINGS_SECURITY na web.
  static const seguranca = 'settings:security';

  /// Hub web: Dados do Parlamentar, IA e Regimentos exigem SETTINGS_IDENTITY.
  static const identidade = 'settings:identity';

  /// A API de IA grava com SETTINGS_EDIT.
  static const configEditar = 'settings:edit';

  /// Hub web: Modelos de Etiquetas (o item do hub usa esta...).
  static const modelosEtiquetas = 'settings:templates';

  /// ...mas a PÁGINA web de etiquetas (label-templates/page.tsx) exige esta.
  static const paginaEtiquetas = 'settings:label_templates';

  /// Hub web: QR Code para eventos.
  static const qrcode = 'settings:qrcode';

  /// As rotas /api/qrcode/* aceitam esta OU `settings:qrcode` (a do hub web).
  static const sistemaConfig = 'system:config';

  /// Leitura de papéis (GET /api/permissions/roles).
  static const configVer = 'settings:view';

  /// Lista de usuários (GET /api/users).
  static const usuariosListar = 'users:list';
}
