// Radar completo, configurações, importação, TSE, ofício por IA e Publicar.

import 'package:dio/dio.dart';

import '../../../core/arquivos/arquivo_remoto.dart';
import '../../../core/network/api_client.dart';
import 'models/config_modelos.dart';
import 'models/publicacao_modelos.dart';
import 'models/radar_completo_modelos.dart';
import 'resposta_api.dart';

class EmendasExtrasDataSource {
  EmendasExtrasDataSource(this._api);

  final ApiClient _api;
  static const base = '/api/mobile/emendas';

  static const _ia = Duration(seconds: 130); // servidor: até 120 s
  static const _importacao = Duration(seconds: 310); // servidor: até 300 s

  /// Radar com a sugestão da IA. `completo=1` pede a lista inteira (enquanto o
  /// servidor ignorar o parâmetro, vem cortada em 50 linhas / 10 alertas).
  Future<RadarCompleto> radarCompleto({int? ano}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/radar',
      queryParameters: {'completo': '1', if (ano != null) 'ano': ano},
      options: Options(receiveTimeout: _ia),
    );
    return RadarCompleto.fromJson(objetoDaResposta(r));
  }

  Future<ConfigEmendas> config() async {
    final r = await _api.get<Map<String, dynamic>>('$base/config');
    return ConfigEmendas.fromJson(objetoDaResposta(r));
  }

  /// PUT /config (exige emendas:config). A chave só vai se foi digitada.
  Future<ConfigEmendas> salvarConfig(Map<String, dynamic> corpo) async {
    final r = await _api.put<Map<String, dynamic>>('$base/config', data: corpo);
    return ConfigEmendas.fromJson(objetoDaResposta(r));
  }

  Future<List<ImportacaoEmendas>> importacoes() async {
    final r = await _api.get<Map<String, dynamic>>('$base/importacoes');
    final d = dadosDaResposta(r);
    return [
      if (d is List)
        for (final e in d)
          if (e is Map)
            ImportacaoEmendas.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// POST /importar: efeito real (cria/atualiza destinações). Pode levar minutos.
  Future<ImportacaoEmendas> importar({int? ano}) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$base/importar',
      data: {if (ano != null) 'ano': ano},
      options: Options(receiveTimeout: _importacao, sendTimeout: _importacao),
    );
    return ImportacaoEmendas.fromJson(objetoDaResposta(r));
  }

  Future<List<CandidatoTse>> buscarCandidatos({
    required String nome,
    String? uf,
    String? cargo,
    int? ano,
  }) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$base/parlamentar-tse/buscar',
      queryParameters: {
        'nome': nome,
        if (uf != null) 'uf': uf,
        if (cargo != null) 'cargo': cargo,
        if (ano != null) 'ano': ano,
      },
    );
    final d = objetoDaResposta(r)['candidatos'];
    return [
      if (d is List)
        for (final e in d)
          if (e is Map) CandidatoTse.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// POST /destinacoes/:id/oficio-indicacao (IA, 201).
  Future<OficioGerado> gerarOficio(int id, Map<String, dynamic> corpo) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$base/destinacoes/$id/oficio-indicacao',
      data: corpo,
      options: Options(receiveTimeout: _ia),
    );
    return OficioGerado.fromJson(objetoDaResposta(r));
  }

  Future<ResultadoPublicar> publicar(int id, Map<String, dynamic> corpo) async {
    final r = await _api.post<Map<String, dynamic>>(
      '$base/destinacoes/$id/publicar',
      data: corpo,
      options: Options(receiveTimeout: _ia),
    );
    return ResultadoPublicar.fromJson(objetoDaResposta(r));
  }

  /// Baixa o QR Code (png) ou a placa (pdf) para a pasta temporária.
  Future<ArquivoBaixado> baixarQrcode(
    ArquivoRemoto remoto,
    int id,
    String formato, {
    String? nomeSugerido,
  }) => remoto.baixar(
    '$base/destinacoes/$id/qrcode',
    query: {'formato': formato},
    nomeSugerido: nomeSugerido ?? 'qrcode-$id.$formato',
  );
}
