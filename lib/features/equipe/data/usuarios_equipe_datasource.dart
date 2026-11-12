// Usuarios: lista via /api/mobile/users; edicao/exclusao via rotas web
// /api/users/:id (aceitam Bearer; permissao users:edit / users:delete).
import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/usuario_modelo.dart';
import 'equipe_http.dart';

class UsuariosEquipeDataSource {
  UsuariosEquipeDataSource(this._api);
  final ApiClient _api;

  Future<List<UsuarioEquipe>> listar({String busca = ''}) async {
    final r = await _api.get<dynamic>(
      '/api/mobile/users',
      queryParameters: {if (busca.trim().isNotEmpty) 'search': busca.trim()},
    );
    final d = desembrulhar(corpoOuErro(r));
    final itens = d is Map ? d['items'] : d;
    if (itens is! List) return const [];
    return [
      for (final e in itens)
        if (e is Map) UsuarioEquipe.fromJson(e),
    ];
  }

  /// PUT /api/users/:id. Lanca ErroApi quando o servidor recusa.
  Future<void> editar(int id, Map<String, dynamic> corpo) async {
    final r = await _api.put<dynamic>('/api/users/$id', data: corpo);
    corpoOuErro(r);
  }

  /// DELETE /api/users/:id (exclusao definitiva no servidor).
  Future<void> excluir(int id) async {
    final Response<dynamic> r = await _api.delete<dynamic>('/api/users/$id');
    corpoOuErro(r);
  }
}
