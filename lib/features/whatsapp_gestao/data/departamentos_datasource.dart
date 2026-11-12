// Departamentos: /api/whatsapp/departments (+ /[id]) e usuarios via
// /api/mobile/users (mesma permissao users:list da rota web /api/users).
import '../domain/departamento_logica.dart';
import 'gestao_http.dart';

class DepartamentosDataSource {
  DepartamentosDataSource(this._h);
  final GestaoHttp _h;

  static const _base = '/api/whatsapp/departments';

  /// A web lista so ativos; aqui trazemos todos para permitir reativar.
  Future<List<Departamento>> listar() async {
    final env = await _h.get(
      _base,
      query: {
        'include_members': 'true',
        'include_stats': 'true',
        'active_only': 'false',
      },
    );
    final d = env['data'];
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) Departamento.fromJson(e.cast<String, dynamic>()),
    ];
  }

  Future<void> criar(Map<String, dynamic> corpo) async {
    await _h.post(_base, corpo);
  }

  Future<void> atualizar(int id, Map<String, dynamic> corpo) async {
    await _h.patch('$_base/$id', corpo);
  }

  /// Equivale ao "Desativar" da web (DELETE faz soft delete e remove membros).
  Future<void> desativar(int id) async {
    await _h.delete('$_base/$id');
  }

  Future<void> reativar(int id) => atualizar(id, {'active': true});

  Future<void> salvarMembros(int id, List<MembroDepartamento> membros) =>
      atualizar(id, {
        'members': [for (final m in membros) m.toJson()],
      });

  /// GET /api/mobile/users -> {data: {items: [...]}}
  Future<List<MembroDepartamento>> usuarios() async {
    final env = await _h.get('/api/mobile/users');
    final itens = dadosDe(env)['items'];
    return [
      if (itens is List)
        for (final u in itens)
          if (u is Map)
            MembroDepartamento(
              userId: int.tryParse('${u['id']}') ?? 0,
              nome: '${u['name'] ?? 'Usuário'}',
              email: u['email']?.toString(),
            ),
    ];
  }
}
