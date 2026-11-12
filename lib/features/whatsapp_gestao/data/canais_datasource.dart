import '../domain/canais_logica.dart';
import 'gestao_http.dart';
import 'permissao_erro.dart';

typedef CanaisSociais = ({EstadoCanal instagram, EstadoCanal messenger});

class CanaisDataSource {
  CanaisDataSource(this._h);
  final GestaoHttp _h;

  static const _perm = 'settings:channels';

  Future<CanaisSociais> sociais() => comMensagem403(() async {
    final env = await _h.get('/api/whatsapp/credentials/list');
    return (
      instagram: canalDeResposta(env, CanalSocial.instagram),
      messenger: canalDeResposta(env, CanalSocial.messenger),
    );
  }, _perm);

  Future<void> desconectar(CanalSocial c) => comMensagem403(
    () => _h.post('/api/channels/disconnect', {'channel': c.chaveApi}),
    _perm,
  );
}
