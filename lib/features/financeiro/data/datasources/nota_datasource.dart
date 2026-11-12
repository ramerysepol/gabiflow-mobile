import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/config_models.dart';
import 'financeiro_http.dart';

/// "Preencher com a nota": POST ia/ler-nota.
class NotaDataSource {
  NotaDataSource(ApiClient api) : _h = FinanceiroHttp(api);

  final FinanceiroHttp _h;

  /// Envia o anexo (multipart `arquivo`): foto JPEG/PNG/WebP (ate 10 MB, lida
  /// por visao) ou texto. PDF/HEIC/GIF voltam com `suportado: false` e `motivo`.
  Future<ResultadoLeituraNota> lerArquivo(String caminho) async {
    final nome = caminho.split(RegExp(r'[\\/]')).last;
    final form = FormData.fromMap({
      'arquivo': await MultipartFile.fromFile(
        caminho,
        filename: nome,
        contentType: _tipo(nome),
      ),
    });
    return ResultadoLeituraNota.fromJson(
      await _h.obj(
        _h.post(
          '/ia/ler-nota',
          corpo: form,
          espera: const Duration(seconds: 120),
        ),
      ),
    );
  }

  /// Envia o texto da nota (colado) em JSON.
  Future<ResultadoLeituraNota> lerTexto(String texto) async =>
      ResultadoLeituraNota.fromJson(
        await _h.obj(_h.post('/ia/ler-nota', corpo: {'texto': texto})),
      );

  static DioMediaType _tipo(String nome) {
    final ext = nome.contains('.') ? nome.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'txt' || 'text' => DioMediaType('text', 'plain'),
      'html' || 'htm' => DioMediaType('text', 'html'),
      'json' => DioMediaType('application', 'json'),
      'pdf' => DioMediaType('application', 'pdf'),
      'png' => DioMediaType('image', 'png'),
      'jpg' || 'jpeg' => DioMediaType('image', 'jpeg'),
      'heic' => DioMediaType('image', 'heic'),
      'webp' => DioMediaType('image', 'webp'),
      _ => DioMediaType('application', 'octet-stream'),
    };
  }
}
