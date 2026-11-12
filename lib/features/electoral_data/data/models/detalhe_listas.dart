import 'coligacao_detalhe_model.dart';
import 'partido_detalhe_model.dart';

/// Listas completas (abas Candidatos e Municípios) de partido ou coligação.
class DetalheListas {
  final List<PartidoCandidatoItem> candidatos;
  final List<PartidoMunicipioItem> municipios;
  final int totalCandidatos;
  final int totalMunicipios;

  const DetalheListas({
    required this.candidatos,
    required this.municipios,
    required this.totalCandidatos,
    required this.totalMunicipios,
  });

  factory DetalheListas.doPartido(PartidoDetalheModel p) => DetalheListas(
    candidatos: p.topCandidatos,
    municipios: p.topMunicipios,
    totalCandidatos: p.totalCandidatos,
    totalMunicipios: p.totalMunicipios,
  );

  factory DetalheListas.daColigacao(ColigacaoDetalheModel c) => DetalheListas(
    candidatos: c.topCandidatos,
    municipios: c.topMunicipios,
    totalCandidatos: c.totalCandidatos,
    totalMunicipios: c.totalMunicipios,
  );
}
