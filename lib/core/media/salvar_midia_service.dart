import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'midia_destino.dart';

/// Resultado de um salvamento, para o feedback ao usuário.
class ResultadoSalvar {
  const ResultadoSalvar({required this.mensagem, this.naGaleria = false});
  final String mensagem;

  /// true => "Abrir" abre a galeria do sistema.
  final bool naGaleria;
}

/// O usuário negou acesso à galeria.
class SemPermissaoGaleria implements Exception {
  const SemPermissaoGaleria();
}

/// Serviço único para salvar fotos/vídeos (galeria) e demais arquivos
/// (pasta do app + share sheet do sistema com "Salvar em Arquivos").
///
/// URLs da API exigem Bearer: o chamador baixa os bytes pelo ApiClient e usa
/// [salvarBytes]. URLs públicas (mídia do WhatsApp) usam [salvarUrl], com um
/// Dio próprio, sem credenciais, para não vazar o token a hosts de terceiros.
class SalvarMidiaService {
  SalvarMidiaService({Dio? dio}) : _dio = dio ?? Dio();
  final Dio _dio;

  static const _album = 'GabiFlow';

  Future<ResultadoSalvar> salvarUrl(
    String url, {
    String? nome,
    String? mime,
    void Function(int, int)? onProgress,
  }) async {
    var seguro = nomeArquivoSeguro(
      nome ?? Uri.tryParse(url)?.pathSegments.lastOrNull,
      mime: mime,
    );
    final dir = await getTemporaryDirectory();
    var caminho =
        '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$seguro';
    final resp = await _dio.download(
      url,
      caminho,
      onReceiveProgress: onProgress,
    );
    // Mime genérico (ex.: "image/*") ou ausente: confia no Content-Type real.
    final tipoReal = resp.headers.value('content-type');
    final generico = mime == null || mime.endsWith('/*');
    final mimeFinal = generico && tipoReal != null ? tipoReal : mime;
    final semExt = extensaoDe(seguro).isEmpty;
    if (semExt || generico) {
      final ajustado = nomeArquivoSeguro(seguro, mime: mimeFinal);
      if (ajustado != seguro) {
        seguro = ajustado;
        caminho = (await File(caminho).rename(
          '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$seguro',
        )).path;
      }
    }
    return _salvarCaminho(
      caminho,
      seguro,
      destinoDaMidia(mime: mimeFinal, nome: seguro),
    );
  }

  Future<ResultadoSalvar> salvarBytes(
    List<int> bytes, {
    required String nome,
    String? mime,
  }) async {
    final seguro = nomeArquivoSeguro(nome, mime: mime);
    final destino = destinoDaMidia(mime: mime, nome: seguro);
    final dir = await getTemporaryDirectory();
    final f = await File(
      '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$seguro',
    ).writeAsBytes(bytes, flush: true);
    return _salvarCaminho(f.path, seguro, destino);
  }

  /// Arquivo já existente no aparelho (ex.: mídia local recém-enviada).
  Future<ResultadoSalvar> salvarCaminho(String caminho, {String? mime}) {
    final nome = nomeArquivoSeguro(caminho, mime: mime);
    return _salvarCaminho(
      caminho,
      nome,
      destinoDaMidia(mime: mime, nome: nome),
    );
  }

  Future<ResultadoSalvar> _salvarCaminho(
    String caminho,
    String nome,
    DestinoMidia destino,
  ) async {
    switch (destino) {
      case DestinoMidia.galeriaImagem:
        await _garantirAcesso();
        await Gal.putImage(caminho, album: _album);
        return const ResultadoSalvar(
          mensagem: 'Salvo na galeria',
          naGaleria: true,
        );
      case DestinoMidia.galeriaVideo:
        await _garantirAcesso();
        await Gal.putVideo(caminho, album: _album);
        return const ResultadoSalvar(
          mensagem: 'Salvo na galeria',
          naGaleria: true,
        );
      case DestinoMidia.arquivo:
        return _salvarArquivo(caminho, nome);
    }
  }

  Future<void> _garantirAcesso() async {
    if (await Gal.hasAccess(toAlbum: true)) return;
    if (!await Gal.requestAccess(toAlbum: true)) {
      throw const SemPermissaoGaleria();
    }
  }

  /// Copia para a pasta "Downloads" do app (sem permissão especial) e abre o
  /// share sheet, onde o usuário escolhe "Salvar em Arquivos"/Downloads/Drive.
  /// O Android 10+ não permite gravar em /Download público sem SAF, por isso
  /// o share sheet é o caminho universal.
  Future<ResultadoSalvar> _salvarArquivo(String origem, String nome) async {
    final base = Platform.isAndroid
        ? (await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory())
        : await getApplicationDocumentsDirectory();
    final pasta = await Directory(
      '${base.path}/Downloads',
    ).create(recursive: true);
    final copia = await File(origem).copy('${pasta.path}/$nome');
    await Share.shareXFiles([XFile(copia.path)], subject: nome);
    return const ResultadoSalvar(mensagem: 'Arquivo pronto para salvar');
  }

  /// Baixa a URL pública e abre o share sheet.
  Future<void> compartilharUrl(String url, {String? nome, String? mime}) async {
    final seguro = nomeArquivoSeguro(
      nome ?? Uri.tryParse(url)?.pathSegments.lastOrNull,
      mime: mime,
    );
    final dir = await getTemporaryDirectory();
    final caminho = '${dir.path}/$seguro';
    await _dio.download(url, caminho);
    await Share.shareXFiles([XFile(caminho)], subject: seguro);
  }

  Future<void> compartilharCaminho(String caminho) =>
      Share.shareXFiles([XFile(caminho)]);

  /// Compartilha bytes (usa o mesmo caminho de arquivo temporário).
  Future<void> compartilharBytes(
    Uint8List bytes, {
    required String nome,
    String? mime,
  }) async {
    final seguro = nomeArquivoSeguro(nome, mime: mime);
    final dir = await getTemporaryDirectory();
    final f = await File(
      '${dir.path}/$seguro',
    ).writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(f.path)], subject: seguro);
  }
}
