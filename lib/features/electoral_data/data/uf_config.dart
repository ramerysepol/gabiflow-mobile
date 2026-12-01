import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Configuração de uma UF habilitada nos Dados Eleitorais.
/// Espelha lib/eleitoral/ufs.ts do projeto web.
class UFConfig {
  const UFConfig({
    required this.sigla,
    required this.nome,
    required this.assetPath,
    required this.center,
    required this.zoom,
    required this.nomes,
    required this.cores,
    required this.keyOf,
    required this.fallbackKey,
    required this.totalMunicipios,
    this.codigos,
    this.semPoligono = const [],
    this.temMapa = true,
  });

  /// UF sem malha embutida no app: nunca desenha o mapa de outro estado.
  factory UFConfig.semMapa(String sigla) => UFConfig(
    sigla: sigla,
    nome: sigla,
    assetPath: '',
    center: const LatLng(-14.2, -51.9),
    zoom: 4.5,
    nomes: const {},
    cores: const {},
    keyOf: _chaveVazia,
    fallbackKey: '',
    totalMunicipios: 0,
    temMapa: false,
  );

  static String _chaveVazia(String _) => '';

  final String sigla;
  final String nome;

  /// False para UF sem mapa embutido ("Mapa indisponível para este estado").
  final bool temMapa;

  /// Total de municípios da UF (cobertura geográfica nos insights).
  final int totalMunicipios;

  /// Malha municipal TopoJSON (assets/geo).
  final String assetPath;

  /// Centro inicial do mapa e zoom (equivalente a mapCenter/mapScale da web).
  final LatLng center;
  final double zoom;

  /// chave da mesorregião -> nome / cor
  final Map<String, String> nomes;
  final Map<String, Color> cores;

  /// código IBGE (7 dígitos) -> chave da mesorregião
  final String Function(String codigoIbge) keyOf;
  final String fallbackKey;

  /// Lookup explícito código IBGE -> mesorregião (UFs geradas; nulo em BA/SP).
  final Map<String, String>? codigos;

  /// Municípios oficiais ainda sem polígono na malha (ficam sem área no mapa).
  final List<String> semPoligono;

  String getMesorregiaoKey(String codigoIbge) => keyOf(codigoIbge);

  Color getCor(String codigoIbge) =>
      cores[keyOf(codigoIbge)] ?? cores[fallbackKey] ?? const Color(0xFF388E3C);

  String getNome(String codigoIbge) =>
      nomes[keyOf(codigoIbge)] ?? nomes[fallbackKey] ?? '';
}
