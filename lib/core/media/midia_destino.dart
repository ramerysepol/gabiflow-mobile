/// Lógica pura para decidir onde salvar uma mídia e como nomear o arquivo.
library;

enum DestinoMidia { galeriaImagem, galeriaVideo, arquivo }

const _extImagem = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif', 'bmp'};
const _extVideo = {'mp4', 'mov', 'm4v', '3gp', 'webm', 'mkv'};

/// Extensão em minúsculas, sem ponto ('' se não houver).
String extensaoDe(String nome) {
  final limpo = nome.split('?').first;
  final i = limpo.lastIndexOf('.');
  if (i < 0 || i == limpo.length - 1) return '';
  return limpo.substring(i + 1).toLowerCase();
}

/// Decide o destino pelo mime; sem mime útil, cai na extensão do nome.
/// SVG e imagens exóticas sem suporte na galeria vão como arquivo.
DestinoMidia destinoDaMidia({String? mime, String? nome}) {
  final m = (mime ?? '').toLowerCase().split(';').first.trim();
  final ext = extensaoDe(nome ?? '');
  if (m.startsWith('image/')) {
    if (m.contains('svg')) return DestinoMidia.arquivo;
    return DestinoMidia.galeriaImagem;
  }
  if (m.startsWith('video/')) return DestinoMidia.galeriaVideo;
  if (_extImagem.contains(ext)) return DestinoMidia.galeriaImagem;
  if (_extVideo.contains(ext)) return DestinoMidia.galeriaVideo;
  return DestinoMidia.arquivo;
}

const _extPorMime = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/gif': 'gif',
  'image/webp': 'webp',
  'video/mp4': 'mp4',
  'video/quicktime': 'mov',
  'video/3gpp': '3gp',
  'audio/ogg': 'ogg',
  'audio/mpeg': 'mp3',
  'audio/mp4': 'm4a',
  'audio/aac': 'aac',
  'application/pdf': 'pdf',
};

/// Nome de arquivo seguro: sem separadores/caracteres de controle, tamanho
/// limitado e com extensão (deduzida do mime quando faltar).
String nomeArquivoSeguro(
  String? nome, {
  String? mime,
  String padrao = 'arquivo',
}) {
  var base = (nome ?? '').split('?').first.split('/').last.split('\\').last;
  base = base
      .replaceAll(RegExp(r'[\x00-\x1F<>:"|?*]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  base = base.replaceAll(RegExp(r'^\.+'), '');
  if (base.isEmpty) base = padrao;
  if (extensaoDe(base).isEmpty) {
    final ext = _extPorMime[(mime ?? '').toLowerCase().split(';').first.trim()];
    if (ext != null) base = '$base.$ext';
  }
  if (base.length > 100) {
    final ext = extensaoDe(base);
    final corpo = base.substring(
      0,
      base.length - (ext.isEmpty ? 0 : ext.length + 1),
    );
    final corte = corpo.substring(0, 100 - (ext.isEmpty ? 0 : ext.length + 1));
    base = ext.isEmpty ? corte : '$corte.$ext';
  }
  return base;
}
