import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

/// Uma candidatura da mesma pessoa (para escolher a eleição anterior).
class CandidaturaPdf {
  const CandidaturaPdf({
    required this.ano,
    required this.cargo,
    required this.uf,
    this.sequencial,
  });

  final int ano;
  final String cargo;
  final String uf;
  final String? sequencial;

  static CandidaturaPdf? tentar(Object? j) {
    if (j is! Map) return null;
    final ano = int.tryParse('${j['ano'] ?? j['ano_eleicao'] ?? ''}');
    if (ano == null) return null;
    return CandidaturaPdf(
      ano: ano,
      cargo: '${j['cargo'] ?? j['ds_cargo'] ?? ''}',
      uf: '${j['uf'] ?? j['estado'] ?? j['sg_uf'] ?? ''}',
      sequencial: j['sequencial']?.toString(),
    );
  }

  String get rotulo => [
    ano.toString(),
    if (cargo.isNotEmpty) cargo,
    if (uf.isNotEmpty) uf,
  ].join(' · ');
}

class CandidaturasResultado {
  const CandidaturasResultado({
    required this.atual,
    required this.anterior,
    required this.candidaturas,
  });

  final CandidaturaPdf? atual;
  final CandidaturaPdf? anterior;
  final List<CandidaturaPdf> candidaturas;

  /// Eleições anteriores à atual que podem ser comparadas.
  List<CandidaturaPdf> get opcoesAnteriores =>
      candidaturas.where((c) => atual == null || c.ano < atual!.ano).toList();
}

/// Endpoints /api/mobile/eleitoral/pdf/* (PDF gerado no servidor).
class PdfRemoteDatasource {
  const PdfRemoteDatasource(this._client);

  final ApiClient _client;
  static const _base = '/api/mobile/eleitoral/pdf';

  Future<Uint8List> comparativo(Map<String, String> query) =>
      _baixar('$_base/comparativo', query);

  Future<Uint8List> hierarquia(Map<String, String> query) =>
      _baixar('$_base/hierarquia', query);

  Future<Uint8List> relatorioCandidato(Map<String, String> query) =>
      _baixar('$_base/relatorio-candidato', query);

  Future<Uint8List> relatorioComparativo(Map<String, String> query) =>
      _baixar('$_base/relatorio-comparativo', query);

  Future<CandidaturasResultado> candidaturas(Map<String, String> query) async {
    final res = await _client.get<Map<String, dynamic>>(
      '$_base/relatorio-comparativo/candidaturas',
      queryParameters: query,
    );
    final json = res.data;
    if (json == null || json['success'] != true) {
      throw Exception(json?['error'] ?? 'Resposta vazia do servidor');
    }
    final d = (json['data'] as Map?) ?? const {};
    return CandidaturasResultado(
      atual: CandidaturaPdf.tentar(d['atual']),
      anterior: CandidaturaPdf.tentar(d['anterior']),
      candidaturas: [
        for (final c in (d['candidaturas'] as List? ?? const []))
          if (CandidaturaPdf.tentar(c) != null) CandidaturaPdf.tentar(c)!,
      ],
    );
  }

  Future<Uint8List> _baixar(String path, Map<String, String> query) async {
    final res = await _client.get<List<int>>(
      path,
      queryParameters: query,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    final bytes = res.data;
    if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
      var motivo = 'Falha ao gerar o PDF (HTTP ${res.statusCode})';
      if (bytes != null && bytes.isNotEmpty) {
        try {
          final json = jsonDecode(utf8.decode(bytes));
          if (json is Map && json['error'] is String) {
            motivo = json['error'] as String;
          }
        } catch (_) {}
      }
      throw Exception(motivo);
    }
    return Uint8List.fromList(bytes);
  }
}
