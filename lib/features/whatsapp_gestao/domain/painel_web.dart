// URL do painel web do gabinete, para o que depende do navegador
// (autorizacao do Facebook/Instagram no popup de Embedded Signup / OAuth).

const caminhoMetaSignup = '/dashboard/settings/whatsapp-credentials?tab=meta';
const caminhoCredenciaisWhatsapp = '/dashboard/settings/whatsapp-credentials';
const caminhoCanais = '/dashboard/settings/channels';

/// null se o subdominio estiver vazio (nao abre URL quebrada).
Uri? montarUrlPainel(String? subdominio, String caminho) {
  final s = (subdominio ?? '').trim();
  if (s.isEmpty) return null;
  return Uri.parse('https://$s.gabiflow.com.br$caminho');
}
