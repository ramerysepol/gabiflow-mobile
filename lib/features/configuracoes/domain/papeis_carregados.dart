/// Aliases de papel que o servidor conhece mesmo sem a resposta informar
/// (lib/permissions.ts, ROLE_ALIASES): `parlamentar` vale como `gestor`.
const aliasesConhecidos = <String, String>{'parlamentar': 'gestor'};

/// Resposta de GET /api/permissions/roles: permissões por papel + aliases.
class PapeisCarregados {
  PapeisCarregados(this.porPapel, [Map<String, String> aliases = const {}])
    : aliases = {...aliasesConhecidos, ...aliases};

  final Map<String, Set<String>> porPapel;
  final Map<String, String> aliases;

  /// Papel que de fato guarda as permissões (resolve o alias; minúsculas).
  String papelEfetivo(String? papel) {
    final p = (papel ?? '').toLowerCase();
    return aliases[p] ?? p;
  }

  /// Permissões do papel, resolvendo o alias (vazio se desconhecido).
  Set<String> doPapel(String? papel) =>
      porPapel[papelEfetivo(papel)] ?? <String>{};

  /// Lê o campo `aliases` (mapa texto→texto); formato inesperado = ignorar.
  static Map<String, String> lerAliases(dynamic bruto) => bruto is Map
      ? {
          for (final e in bruto.entries)
            if (e.value is String) '${e.key}'.toLowerCase(): e.value as String,
        }
      : const {};
}
