// Auditoria: rota web GET /api/audit (Bearer ok; permissao audit:view).
import '../../../core/network/api_client.dart';
import '../domain/auditoria_modelo.dart';
import 'equipe_http.dart';

class AuditoriaDataSource {
  AuditoriaDataSource(this._api);
  final ApiClient _api;

  Future<PaginaAuditoria> listar(
    FiltroAuditoria filtro, {
    int limite = 15,
    int deslocamento = 0,
  }) async {
    final r = await _api.get<dynamic>(
      '/api/audit',
      queryParameters: {
        ...filtro.toQuery(),
        'limit': '$limite',
        'offset': '$deslocamento',
      },
    );
    final d = corpoOuErro(r);
    return d is Map ? PaginaAuditoria.fromJson(d) : const PaginaAuditoria();
  }
}
