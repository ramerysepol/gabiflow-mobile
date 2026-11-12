// Canais de atendimento (web: settings/channels): Instagram, Messenger e
// chat do site. Rotas: /api/whatsapp/credentials/list e /api/channels/disconnect.

enum CanalSocial { instagram, messenger }

extension CanalSocialInfo on CanalSocial {
  String get rotulo => switch (this) {
    CanalSocial.instagram => 'Instagram DM',
    CanalSocial.messenger => 'Facebook Messenger',
  };
  String get chaveApi => name; // 'instagram' | 'messenger'
}

class EstadoCanal {
  const EstadoCanal({required this.conectado, this.nomeConta});
  final bool conectado;
  final String? nomeConta;
}

/// `channels.instagram` / `channels.messenger` de credentials/list.
EstadoCanal canalDeResposta(Map<String, dynamic> env, CanalSocial c) {
  final ch = env['channels'];
  final m = ch is Map ? ch[c.chaveApi] : null;
  if (m is! Map) return const EstadoCanal(conectado: false);
  final nome = (c == CanalSocial.instagram ? m['accountName'] : m['pageName'])
      ?.toString();
  return EstadoCanal(
    conectado: m['connected'] == true,
    nomeConta: (nome == null || nome.isEmpty) ? null : nome,
  );
}

final _corHex = RegExp(r'^#[0-9a-fA-F]{6}$');

bool corValida(String c) => _corHex.hasMatch(c.trim());

/// Mesmo trecho da pagina web, com aspas/sinais escapados no titulo.
String codigoWidgetSite({
  required String subdominio,
  required String cor,
  required String titulo,
}) {
  final t = titulo
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return '<script src="https://$subdominio.gabiflow.com.br/widget/gabiflow-chat.js" '
      'data-color="${cor.trim()}" data-title="$t"></script>';
}
