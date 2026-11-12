import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'preferencias_aparencia.dart';
import 'tenant_theme_provider.dart' show parseHexColor;

/// Aparência efetiva de um usuário, a partir do `appearance` do servidor.
class AparenciaResolvida {
  const AparenciaResolvida({
    required this.modo,
    required this.cor,
    required this.preferencias,
  });
  final ThemeMode modo;

  /// Nulo = sem cor própria (vale a cor padrão do gabinete).
  final Color? cor;
  final PreferenciasAparencia preferencias;
}

/// `appearance` nulo, ausente ou campos faltando = PADRÃO. Nunca herda o que
/// estava na tela/aparelho (tema de um usuário não pode vazar para o próximo).
AparenciaResolvida resolverAparencia(Object? appearance) {
  final m = appearance is Map ? appearance : const <dynamic, dynamic>{};
  final modo = m['displayMode'];
  final cor = m['primaryColor'];
  return AparenciaResolvida(
    modo: switch (modo) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    },
    cor: cor is String ? parseHexColor(cor) : null,
    preferencias: PreferenciasAparencia.deMapa(m),
  );
}

/// Cor padrão sem preferência de usuário: a oficial do gabinete gravada na
/// config do tenant (`cor_gabinete`) ou a semente do app.
Color corPadraoDoGabinete(Map<String, dynamic>? configTenant) {
  final c = configTenant?['cor_gabinete'];
  return (c is String ? parseHexColor(c) : null) ?? AppColors.defaultSeed;
}
