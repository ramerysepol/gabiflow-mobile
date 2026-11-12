import 'package:flutter/material.dart';

/// Argumentos passados (via go_router extra) entre as telas do comparativo
/// município -> bairros -> seções.
class ComparativoArgs {
  final String municipio; // IBGE 7
  final String nomeMunicipio;
  final String candA;
  final String candB;
  final String nomeA;
  final String nomeB;

  /// Candidatos opcionais C e D (só o nível de bairros/zonas os usa).
  final String? candC;
  final String? candD;
  final String? nomeC;
  final String? nomeD;
  final String? bairro;

  /// Zona eleitoral que restringe as seções do bairro (null = todas).
  final String? zona;

  const ComparativoArgs({
    required this.municipio,
    required this.nomeMunicipio,
    required this.candA,
    required this.candB,
    required this.nomeA,
    required this.nomeB,
    this.candC,
    this.candD,
    this.nomeC,
    this.nomeD,
    this.bairro,
    this.zona,
  });

  /// Sequenciais na ordem A, B, C, D (apenas os informados).
  List<String> get sequenciais => [
    candA,
    candB,
    if (candC != null && candC!.isNotEmpty) candC!,
    if (candD != null && candD!.isNotEmpty) candD!,
  ];

  ComparativoArgs comBairro(String b, {String? zona}) => ComparativoArgs(
    municipio: municipio,
    nomeMunicipio: nomeMunicipio,
    candA: candA,
    candB: candB,
    nomeA: nomeA,
    nomeB: nomeB,
    candC: candC,
    candD: candD,
    nomeC: nomeC,
    nomeD: nomeD,
    bairro: b,
    zona: zona,
  );
}

const _coresCandidatos = [
  null, // A: primary do tema
  null, // B: laranja
  Color(0xFF2E9E6B), // C: verde
  Color(0xFF8E4EC6), // D: roxo
];

/// Cor do candidato na posição [i] (0 = A ... 3 = D).
Color corComparativo(int i, ColorScheme cs) => switch (i) {
  0 => cs.primary,
  1 => Colors.orange.shade700,
  _ => _coresCandidatos[i.clamp(2, 3)]!,
};

/// Cores A/B do comparativo (mesmo visual da página de comparação).
Color corComparativoA(ColorScheme cs) => corComparativo(0, cs);
Color corComparativoB(ColorScheme cs) => corComparativo(1, cs);
