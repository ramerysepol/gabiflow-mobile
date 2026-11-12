import '../../../../core/network/api_client.dart';
import '../models/candidato_model.dart';
import '../models/candidato_stats_model.dart';
import '../models/coligacao_detalhe_model.dart';
import '../models/comparacao_model.dart';
import '../models/comparativo_bairro_model.dart';
import '../models/comparativo_zonas_model.dart';
import '../models/estatisticas_model.dart';
import '../models/filtros_model.dart';
import '../models/hierarquia_nivel_model.dart';
import '../models/municipio_eleitos_model.dart';
import '../models/municipio_voto_model.dart';
import '../models/partido_detalhe_model.dart';
import '../models/ranking_model.dart';

class EleitoralRemoteDatasource {
  const EleitoralRemoteDatasource(this._client);

  final ApiClient _client;

  Future<FiltrosModel> getFiltros({
    int? ano,
    String? estado,
    String cargo = '',
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/filtros',
      queryParameters: {
        if (ano != null) 'ano': ano,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
        if (cargo.isNotEmpty) 'cargo': cargo,
      },
    );
    final data = _extractData(res.data);
    return FiltrosModel.fromJson(data as Map<String, dynamic>);
  }

  Future<CandidatosPage> getCandidatos({
    required int ano,
    required String estado,
    required String cargo,
    String search = '',
    String municipio = '',
    String partido = '',
    String situacao = '',
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/candidatos',
      queryParameters: {
        'ano': ano,
        'estado': estado,
        'cargo': cargo,
        if (search.isNotEmpty) 'search': search,
        if (municipio.isNotEmpty) 'municipio': municipio,
        if (partido.isNotEmpty) 'partido': partido,
        if (situacao.isNotEmpty && situacao != 'todos') 'situacao': situacao,
        'page': page,
        'limit': limit,
      },
    );
    final data = _extractData(res.data);
    return CandidatosPage.fromJson(data as Map<String, dynamic>);
  }

  Future<CandidatoFullModel> getCandidatoDetalhe({
    required String sequencial,
    required int ano,
    required String estado,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/candidato/$sequencial',
      queryParameters: {'ano': ano, 'estado': estado},
    );
    final data = _extractData(res.data);
    return CandidatoFullModel.fromJson(data as Map<String, dynamic>);
  }

  Future<MapaMunicipiosData> getMapaCandidato({
    required String sequencial,
    required int ano,
    required String estado,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/candidato/$sequencial/mapa',
      queryParameters: {'ano': ano, 'estado': estado},
    );
    final data = _extractData(res.data);
    return MapaMunicipiosData.fromJson(data as Map<String, dynamic>);
  }

  Future<HierarquiaNivelModel> getHierarquia({
    required String sequencial,
    required int ano,
    required String estado,
    required String nivel,
    String? paiId,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/candidato/$sequencial/hierarquia',
      queryParameters: {
        'ano': ano,
        'estado': estado,
        'nivel': nivel,
        if (paiId != null) 'pai_id': paiId,
      },
    );
    final data = _extractData(res.data);
    return HierarquiaNivelModel.fromJson(data as Map<String, dynamic>);
  }

  Future<ComparacaoModel> comparar({
    required List<String> sequenciais,
    required int ano,
    required String estado,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/comparar',
      queryParameters: {
        'sequenciais': sequenciais.join(','),
        'ano': ano,
        'estado': estado,
      },
    );
    final data = _extractData(res.data);
    return ComparacaoModel.fromJson(data as Map<String, dynamic>);
  }

  Future<RankingModel> getRanking({
    required String tipo,
    required int ano,
    required String estado,
    required String cargo,
    int limit = 50,
    String municipio = '',
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/rankings',
      queryParameters: {
        'tipo': tipo,
        'ano': ano,
        'estado': estado,
        'cargo': cargo,
        'limit': limit,
        if (municipio.isNotEmpty) 'municipio': municipio,
      },
    );
    final data = _extractData(res.data);
    return RankingModel.fromJson(data as Map<String, dynamic>);
  }

  Future<MunicipioEleitosModel> getEleitosDoMunicipio({
    required String idMunicipio,
    required int ano,
    required String estado,
    required String cargo,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/municipio/$idMunicipio/eleitos',
      queryParameters: {
        'ano': ano,
        'estado': estado,
        if (cargo.isNotEmpty) 'cargo': cargo,
      },
    );
    final data = _extractData(res.data);
    return MunicipioEleitosModel.fromJson(data as Map<String, dynamic>);
  }

  Future<EstatisticasModel> getEstatisticas({
    required int ano,
    required String estado,
    String cargo = '',
    Map<String, String> extras = const {},
    String? partidosLimit,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/estatisticas',
      queryParameters: {
        'ano': ano,
        'estado': estado,
        if (cargo.isNotEmpty) 'cargo': cargo,
        if (partidosLimit != null) 'partidos_limit': partidosLimit,
        ...extras,
      },
    );
    final data = _extractData(res.data);
    return EstatisticasModel.fromJson(data as Map<String, dynamic>);
  }

  Future<PartidoDetalheModel> getPartidoDetalhe({
    required String sigla,
    required int ano,
    required String estado,
    String cargo = '',
    String municipio = '',
    int? candidatosLimit,
    int? municipiosLimit,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/partido/${Uri.encodeComponent(sigla)}',
      queryParameters: {
        'ano': ano,
        'estado': estado,
        if (cargo.isNotEmpty) 'cargo': cargo,
        if (municipio.isNotEmpty) 'municipio': municipio,
        if (candidatosLimit != null) 'candidatos_limit': candidatosLimit,
        if (municipiosLimit != null) 'municipios_limit': municipiosLimit,
      },
    );
    final data = _extractData(res.data);
    return PartidoDetalheModel.fromJson(data as Map<String, dynamic>);
  }

  Future<ColigacaoDetalheModel> getColigacaoDetalhe({
    required String nome,
    required int ano,
    required String estado,
    String cargo = '',
    String municipio = '',
    int? candidatosLimit,
    int? municipiosLimit,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/coligacao',
      queryParameters: {
        'nome': nome,
        'ano': ano,
        'estado': estado,
        if (cargo.isNotEmpty) 'cargo': cargo,
        if (municipio.isNotEmpty) 'municipio': municipio,
        if (candidatosLimit != null) 'candidatos_limit': candidatosLimit,
        if (municipiosLimit != null) 'municipios_limit': municipiosLimit,
      },
    );
    final data = _extractData(res.data);
    return ColigacaoDetalheModel.fromJson(data as Map<String, dynamic>);
  }

  /// Parâmetros base do comparar-bairro: cand_a..cand_d (2 a 4 sequenciais).
  Map<String, dynamic> _paramsComparar({
    required int ano,
    required String estado,
    required String municipio,
    required List<String> candidatos,
  }) {
    const chaves = ['cand_a', 'cand_b', 'cand_c', 'cand_d'];
    return {
      'ano': ano,
      'estado': estado,
      'municipio': municipio,
      for (var i = 0; i < candidatos.length && i < chaves.length; i++)
        chaves[i]: candidatos[i],
    };
  }

  Future<dynamic> _getComparar(Map<String, dynamic> params) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/comparar-bairro',
      queryParameters: params,
    );
    return _extractData(res.data);
  }

  Future<BairrosComparativoModel> getBairrosComparativo({
    required int ano,
    required String estado,
    required String municipio,
    required List<String> candidatos,
  }) async {
    final data = await _getComparar(
      _paramsComparar(
        ano: ano,
        estado: estado,
        municipio: municipio,
        candidatos: candidatos,
      ),
    );
    return BairrosComparativoModel.fromJson(data as Map<String, dynamic>);
  }

  /// Árvore zona -> bairros (`agrupar=zona`).
  Future<ZonasComparativoModel> getZonasComparativo({
    required int ano,
    required String estado,
    required String municipio,
    required List<String> candidatos,
  }) async {
    final data = await _getComparar({
      ..._paramsComparar(
        ano: ano,
        estado: estado,
        municipio: municipio,
        candidatos: candidatos,
      ),
      'agrupar': 'zona',
    });
    return ZonasComparativoModel.fromJson(data as Map<String, dynamic>);
  }

  /// Seções de um bairro (A x B); [zona] restringe às seções daquela zona.
  Future<SecoesComparativoModel> getSecoesComparativo({
    required int ano,
    required String estado,
    required String municipio,
    required String candA,
    required String candB,
    required String bairro,
    String? zona,
  }) async {
    final data = await _getComparar({
      ..._paramsComparar(
        ano: ano,
        estado: estado,
        municipio: municipio,
        candidatos: [candA, candB],
      ),
      'bairro': bairro,
      if (zona != null && zona.isNotEmpty) 'zona': zona,
    });
    return SecoesComparativoModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> getBairros({
    required int ano,
    required String estado,
    required String municipio,
  }) async {
    final res = await _client.get<Map<String, dynamic>>(
      '/api/mobile/eleitoral/bairros',
      queryParameters: {'ano': ano, 'estado': estado, 'municipio': municipio},
    );
    return (_extractData(res.data) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  dynamic _extractData(Map<String, dynamic>? json) {
    if (json == null) throw Exception('Resposta vazia do servidor');
    if (json['success'] != true) {
      throw Exception(json['error'] ?? 'Erro desconhecido');
    }
    return json['data'];
  }
}
