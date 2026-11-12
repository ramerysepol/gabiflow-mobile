import '../data/models/ia_models.dart';

/// Lógica pura do Radar Territorial e da Central de Alertas
/// (porte de radar/page.tsx e alertas/page.tsx da web).

enum OrdemRadar { score, votos, constituintes, demandas, nome }

/// Municípios com votos mas sem presença do gabinete (web: top 6).
List<IaRadarMunicipio> radarAlertasSemPresenca(
  List<IaRadarMunicipio> todos, {
  int limite = 6,
}) {
  return todos
      .where((m) => m.classificacao == 'apenas_votos')
      .take(limite)
      .toList();
}

/// Ordena a tabela completa. Nome ordena crescente; o resto, decrescente.
List<IaRadarMunicipio> ordenarRadar(
  List<IaRadarMunicipio> todos,
  OrdemRadar ordem,
) {
  final l = [...todos];
  l.sort(
    (a, b) => switch (ordem) {
      OrdemRadar.score => b.score.compareTo(a.score),
      OrdemRadar.votos => b.votos.compareTo(a.votos),
      OrdemRadar.constituintes => b.constituintes.compareTo(a.constituintes),
      OrdemRadar.demandas => b.demandas.compareTo(a.demandas),
      OrdemRadar.nome => a.nomeMunicipio.compareTo(b.nomeMunicipio),
    },
  );
  return l;
}

String rotuloClassificacaoRadar(String c) => switch (c) {
  'forte' => 'Presença forte',
  'moderada' => 'Moderada',
  'apenas_votos' => 'Apenas votos',
  _ => 'Sem presença',
};

/// Ordem e rótulos dos grupos de alertas (igual à web).
const ordemTiposAlerta = ['urgente', 'risco', 'oportunidade', 'info'];

String rotuloTipoAlerta(String t) => switch (t) {
  'urgente' => 'Urgente',
  'risco' => 'Risco',
  'oportunidade' => 'Oportunidade',
  _ => 'Info',
};

/// Agrupa alertas por tipo na ordem da web; tipos desconhecidos viram info.
Map<String, List<IaAlertaModel>> agruparAlertas(List<IaAlertaModel> alertas) {
  final out = <String, List<IaAlertaModel>>{
    for (final t in ordemTiposAlerta) t: [],
  };
  for (final a in alertas) {
    final t = ordemTiposAlerta.contains(a.tipo) ? a.tipo : 'info';
    out[t]!.add(a);
  }
  out.removeWhere((_, v) => v.isEmpty);
  return out;
}
