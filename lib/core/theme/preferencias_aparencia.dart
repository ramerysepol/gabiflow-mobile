/// Preferências de aparência da web levadas ao app: densidade, raio dos cantos
/// e tamanho da fonte (`density`, `radius`, `fontSize` de
/// /api/settings/appearance). Lógica pura. `null` em qualquer campo = nunca
/// configurado = o app fica exatamente como sempre foi.
library;

import 'package:flutter/material.dart';

enum DensidadeApp {
  compact('compact', 'Compacto'),
  comfortable('comfortable', 'Confortável'),
  spacious('spacious', 'Espaçoso');

  const DensidadeApp(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  static DensidadeApp? ler(Object? v) {
    for (final d in values) {
      if (d.valor == v) return d;
    }
    return null;
  }
}

enum RaioApp {
  sharp('sharp', 'Reto'),
  soft('soft', 'Suave'),
  rounded('rounded', 'Arredondado'),
  pill('pill', 'Pílula');

  const RaioApp(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  static RaioApp? ler(Object? v) {
    for (final d in values) {
      if (d.valor == v) return d;
    }
    return null;
  }
}

enum FonteApp {
  small('small', 'Pequeno', 0.9),
  medium('medium', 'Médio', 1.0),
  large('large', 'Grande', 1.15);

  const FonteApp(this.valor, this.rotulo, this.fator);
  final String valor;
  final String rotulo;
  final double fator;

  static FonteApp? ler(Object? v) {
    for (final d in values) {
      if (d.valor == v) return d;
    }
    return null;
  }
}

/// Faixa segura da escala de texto final (sistema x preferência).
const double escalaTextoMinima = 0.85;
const double escalaTextoMaxima = 1.4;

/// Escala final = escala do sistema x fator escolhido, dentro da faixa segura.
/// Sem preferência, devolve a escala do sistema sem tocar nela.
double escalaTexto(double escalaSistema, FonteApp? fonte) {
  if (fonte == null) return escalaSistema;
  return (escalaSistema * fonte.fator).clamp(
    escalaTextoMinima,
    escalaTextoMaxima,
  );
}

/// Raio efetivo de um componente cuja medida padrão é [base]. "Arredondado"
/// (padrão da web) e sem preferência mantêm o valor original; valores
/// "infinitos" (pílula do componente) nunca são alterados.
double raioAjustado(double base, RaioApp? raio) {
  if (raio == null || base >= 1000) return base;
  return switch (raio) {
    RaioApp.sharp => 0,
    RaioApp.soft => base * 0.45,
    RaioApp.rounded => base,
    RaioApp.pill => (base * 1.75).clamp(0, 28).toDouble(),
  };
}

/// "Confortável" = padrão do app (VisualDensity.standard).
VisualDensity? densidadeVisual(DensidadeApp? d) => switch (d) {
  null || DensidadeApp.comfortable => null,
  DensidadeApp.compact => const VisualDensity(horizontal: -1, vertical: -1),
  DensidadeApp.spacious => const VisualDensity(horizontal: 1, vertical: 1),
};

class PreferenciasAparencia {
  const PreferenciasAparencia({this.densidade, this.raio, this.fonte});

  final DensidadeApp? densidade;
  final RaioApp? raio;
  final FonteApp? fonte;

  static const PreferenciasAparencia padrao = PreferenciasAparencia();

  /// Lê o mapa `appearance` do servidor; chave ausente/inválida = sem preferência.
  factory PreferenciasAparencia.deMapa(Map<dynamic, dynamic> a) =>
      PreferenciasAparencia(
        densidade: DensidadeApp.ler(a['density']),
        raio: RaioApp.ler(a['radius']),
        fonte: FonteApp.ler(a['fontSize']),
      );

  PreferenciasAparencia copiar({
    DensidadeApp? densidade,
    RaioApp? raio,
    FonteApp? fonte,
  }) => PreferenciasAparencia(
    densidade: densidade ?? this.densidade,
    raio: raio ?? this.raio,
    fonte: fonte ?? this.fonte,
  );

  /// Mesclagem a partir do servidor: só sobrescreve o que ele informou.
  PreferenciasAparencia mesclar(PreferenciasAparencia o) =>
      copiar(densidade: o.densidade, raio: o.raio, fonte: o.fonte);

  @override
  bool operator ==(Object other) =>
      other is PreferenciasAparencia &&
      other.densidade == densidade &&
      other.raio == raio &&
      other.fonte == fonte;

  @override
  int get hashCode => Object.hash(densidade, raio, fonte);
}
