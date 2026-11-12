import '../../../core/network/api_client.dart';
import '../domain/papeis_carregados.dart';
import 'config_http.dart';

/// Usuário com as permissões personalizadas (lista vazia = vale o papel).
class UsuarioPermissoes {
  const UsuarioPermissoes({
    required this.id,
    required this.nome,
    required this.email,
    required this.papel,
    required this.personalizadas,
  });
  final String id;
  final String nome;
  final String email;
  final String papel;
  final Set<String> personalizadas;
}

/// Rotas WEB (Bearer): /api/permissions/roles, /api/users e
/// /api/users/:id/permissions. Formatos: papéis `{success,data:{papel:[...]}}`;
/// usuários `{success,data:[...]}`; PUT de usuário devolve `user`.
class SegurancaRepositorio {
  SegurancaRepositorio(this._api);
  final ApiClient _api;

  static Set<String> _conjunto(dynamic v) =>
      v is List ? {for (final e in v) '$e'} : <String>{};

  /// Permissões de cada papel (do banco, ou o padrão do sistema).
  Future<PapeisCarregados> carregarPapeis() async {
    final r = await executar(() => _api.get<dynamic>('/api/permissions/roles'));
    final corpo = corpoOk(r, 'Não foi possível carregar os papéis');
    final data = corpo['data'];
    if (data is! Map) throw ConfigErro('Resposta inesperada do servidor.');
    return PapeisCarregados({
      for (final e in data.entries) '${e.key}': _conjunto(e.value),
    }, PapeisCarregados.lerAliases(corpo['aliases']));
  }

  /// Envia SÓ os papéis alterados (o servidor atualiza papel a papel).
  /// Apenas administradores conseguem; o servidor valida.
  Future<void> salvarPapeis(Map<String, List<String>> alterados) async {
    final r = await executar(
      () => _api.put<dynamic>(
        '/api/permissions/roles',
        data: {'rolePermissions': alterados},
      ),
    );
    corpoOk(r, 'Não foi possível salvar as permissões');
  }

  Future<void> limparCache() async {
    final r = await executar(
      () => _api.post<dynamic>(
        '/api/permissions/cache/clear',
        data: <String, dynamic>{},
      ),
    );
    corpoOk(r, 'Não foi possível limpar o cache');
  }

  Future<List<UsuarioPermissoes>> listarUsuarios() async {
    final r = await executar(() => _api.get<dynamic>('/api/users'));
    final d = r.data;
    final lista = (d is Map && d['success'] != false) ? d['data'] : d;
    if (lista is! List) {
      final corpo = corpoOk(r, 'Não foi possível carregar os usuários');
      throw ConfigErro('Formato inesperado: ${corpo.keys.join(', ')}');
    }
    return [
      for (final u in lista)
        if (u is Map)
          UsuarioPermissoes(
            id: '${u['id']}',
            nome: '${u['name'] ?? ''}',
            email: '${u['email'] ?? ''}',
            papel: '${u['role'] ?? 'user'}',
            personalizadas: _conjunto(u['custom_permissions']),
          ),
    ];
  }

  Future<void> salvarPermissoesUsuario(
    String id,
    List<String> permissoes,
  ) async {
    final r = await executar(
      () => _api.put<dynamic>(
        '/api/users/$id/permissions',
        data: {'permissions': permissoes},
      ),
    );
    corpoOk(r, 'Não foi possível salvar as permissões do usuário');
  }
}
