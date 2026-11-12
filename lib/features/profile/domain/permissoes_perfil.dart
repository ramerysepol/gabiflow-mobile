/// Permissões usadas pelo hub de perfil/configurações. As chaves são as da
/// web (lib/permissions.ts) e ainda não constam em lib/core/auth/permissoes.dart.
abstract final class PermissoesPerfil {
  /// Exigida pelo item "Dados do Parlamentar" no hub da web.
  static const identidade = 'settings:identity';

  /// Exigida pela própria página de Dados do Parlamentar na web.
  static const dadosParlamentar = 'settings:parliamentarian';

  /// Google Calendar (hub da web: SCHEDULE_CREATE).
  static const googleCalendar = 'schedule:create';
}
