import 'comparativo_bairro_model.dart';
import 'comparativo_json.dart';

/// Zona eleitoral com seus bairros (votos restritos às seções da zona).
class ZonaComparativaItem {
  final String zona;
  final List<int> votos;
  final int secoes;
  final List<BairroComparativoItem> bairros;

  const ZonaComparativaItem({
    required this.zona,
    required this.votos,
    required this.secoes,
    required this.bairros,
  });

  factory ZonaComparativaItem.fromJson(Map<String, dynamic> j) =>
      ZonaComparativaItem(
        zona: j['zona']?.toString() ?? '',
        votos: jsonIntList(j['votos'], [
          jsonInt(j['votosA']),
          jsonInt(j['votosB']),
        ]),
        secoes: jsonInt(j['secoes']),
        bairros: (j['bairros'] as List? ?? [])
            .map((e) => BairroComparativoItem.fromJson(jsonMap(e)))
            .toList(),
      );
}

/// Resposta de `comparar-bairro?agrupar=zona`.
class ZonasComparativoModel {
  final List<CandidatoResumoModel> candidatos;
  final List<ZonaComparativaItem> zonas;
  final List<int> totalVotos;
  final int totalZonas;
  final int totalBairros;
  final int totalSecoes;

  const ZonasComparativoModel({
    required this.candidatos,
    required this.zonas,
    required this.totalVotos,
    required this.totalZonas,
    required this.totalBairros,
    required this.totalSecoes,
  });

  factory ZonasComparativoModel.fromJson(Map<String, dynamic> j) {
    final t = jsonMap(j['totais']);
    final zonas = (j['zonas'] as List? ?? [])
        .map((e) => ZonaComparativaItem.fromJson(jsonMap(e)))
        .toList();
    return ZonasComparativoModel(
      candidatos: lerCandidatos(jsonMap(j['candidatos'])),
      zonas: zonas,
      totalVotos: jsonIntList(t['votos'], [
        jsonInt(t['votosA']),
        jsonInt(t['votosB']),
      ]),
      totalZonas: t.containsKey('zonas') ? jsonInt(t['zonas']) : zonas.length,
      totalBairros: jsonInt(t['bairros']),
      totalSecoes: jsonInt(t['secoes']),
    );
  }
}
