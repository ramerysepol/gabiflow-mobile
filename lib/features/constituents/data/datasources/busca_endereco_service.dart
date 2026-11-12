/// CEP (opencep.com, o mesmo do painel) e geocodificação (Nominatim/OSM).
/// Serviços públicos: Dio sem interceptors, para não vazar o token do app.
library;

import 'package:dio/dio.dart';

import '../../domain/busca_endereco.dart';

class BuscaEnderecoService {
  BuscaEnderecoService([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              validateStatus: (s) => s != null && s < 500,
              headers: {'User-Agent': 'GabiFlowMobile/1.0'},
            ),
          );

  final Dio _dio;

  /// Nulo quando o CEP não existe.
  Future<EnderecoCep?> buscarCep(String cep) async {
    final d = cep.replaceAll(RegExp(r'\D'), '');
    if (d.length != 8) return null;
    final r = await _dio.get<dynamic>('https://opencep.com/v1/$d.json');
    if (r.statusCode != 200) return null;
    return EnderecoCep.deJson(r.data);
  }

  /// Tenta as consultas da mais precisa à mais genérica; nulo se nenhuma
  /// achar (nunca inventa coordenada).
  Future<({double lat, double lng})?> geocodificar(
    List<String> consultas,
  ) async {
    for (final q in consultas) {
      try {
        final r = await _dio.get<dynamic>(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {
            'format': 'json',
            'limit': 1,
            'countrycodes': 'br',
            'q': q,
          },
        );
        if (r.statusCode != 200) continue;
        final c = lerCoordenadaNominatim(r.data);
        if (c != null) return c;
      } catch (_) {
        continue;
      }
    }
    return null;
  }
}
