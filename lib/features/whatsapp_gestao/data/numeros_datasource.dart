// Numeros e conexao: mesmas rotas de settings/channels e whatsapp-credentials.
import '../domain/conexao_qr_logica.dart';
import '../domain/numeros_logica.dart';
import 'gestao_http.dart';
import 'permissao_erro.dart';

class NumerosDataSource {
  NumerosDataSource(this._h);
  final GestaoHttp _h;

  static const _perm = 'settings:whatsapp_credentials';
  static const _pm = '/api/whatsapp/phone-management';

  Future<T> _p<T>(Future<T> Function() f) => comMensagem403(f, _perm);

  Future<List<NumeroGabinete>> numeros() => _p(
    () async =>
        numerosDeResposta(await _h.get('/api/whatsapp/credentials/list')),
  );

  Future<void> definirPadrao(int id) => _p(
    () => _h.put('/api/whatsapp/credentials/set-default', {'credentialId': id}),
  );

  /// Z-API nao passa por channels/disconnect (la whatsapp = meta_oficial).
  Future<void> desconectarMeta(int id) => _p(
    () => _h.post('/api/channels/disconnect', {
      'channel': 'whatsapp',
      'credentialId': id,
    }),
  );

  /// Campos extras do numero Meta (wabaId, status do nome, verificacao).
  Future<List<Map<String, dynamic>>> numerosMetaBrutos() => _p(() async {
    final d = (await _h.get('$_pm/numbers', aceitaFalha: true))['data'];
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) e.cast<String, dynamic>(),
    ];
  });

  Future<void> registrarMeta(String phoneNumberId, String pin) => _p(
    () =>
        _h.post('$_pm/register', {'phoneNumberId': phoneNumberId, 'pin': pin}),
  );

  Future<void> pedirCodigoMeta(String phoneNumberId, String metodo) => _p(
    () => _h.post('$_pm/verify', {
      'phoneNumberId': phoneNumberId,
      'codeMethod': metodo,
    }),
  );

  Future<void> confirmarCodigoMeta(String phoneNumberId, String codigo) => _p(
    () =>
        _h.put('$_pm/verify', {'phoneNumberId': phoneNumberId, 'code': codigo}),
  );

  Future<void> trocarNomeMeta(String phoneNumberId, String nome) => _p(
    () => _h.post('$_pm/display-name', {
      'phoneNumberId': phoneNumberId,
      'verifiedName': nome,
    }),
  );

  // ── Z-API ────────────────────────────────────────────────────────────

  Future<EstadoQr> statusZapi(EstadoQr atual) => _p(() async {
    final env = await _h.get('/api/whatsapp/zapi/status');
    return interpretarStatus(dadosDe(env), atual);
  });

  /// GET zapi/connect: QR novo (ou ja conectado). 400 = sem credenciais.
  Future<EstadoQr> qrZapi() => _p(() async {
    final env = await _h.get('/api/whatsapp/zapi/connect', aceitaFalha: true);
    if (env['success'] == false) {
      final msg = '${env['error'] ?? ''}';
      if (msg.contains('não configuradas') ||
          msg.contains('nao configuradas')) {
        return const EstadoQr(FaseQr.semCredenciais);
      }
      return EstadoQr(FaseQr.erro, mensagem: msg.isEmpty ? null : msg);
    }
    return interpretarConnect(dadosDe(env));
  });

  Future<void> desconectarZapi() => _p(
    () => _h.post('/api/whatsapp/zapi/disconnect', const <String, dynamic>{}),
  );
}
