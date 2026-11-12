/// Cor de identidade de cada atalho/modulo (gradiente escuro -> claro), num
/// unico lugar. Acao e modulo relacionados usam a mesma familia de cor. Todas
/// permitem texto e icone brancos (tema claro e escuro).
library;

import 'package:flutter/painting.dart';

const _c = Color.new;

final coresAtalhos = <String, List<Color>>{
  // Cores herdadas da versao publicada e das abas.
  'atendimento': [_c(0xFF128C7E), _c(0xFF25D366)],
  'eleitoral': [_c(0xFF16213E), _c(0xFF3949AB)],
  'municipes': [_c(0xFF1976D2), _c(0xFF42A5F5)],
  'acao_municipe': [_c(0xFF1976D2), _c(0xFF42A5F5)],
  'demandas': [_c(0xFFEF6C00), _c(0xFFFFA726)],
  'acao_demanda': [_c(0xFFEF6C00), _c(0xFFFFA726)],
  'agenda': [_c(0xFF00897B), _c(0xFF26A69A)],
  'acao_evento': [_c(0xFF00695C), _c(0xFF4DB6AC)],
  'acao_social': [_c(0xFFC2185B), _c(0xFFEC407A)],
  // Modulos novos.
  'colaboradores': [_c(0xFF546E7A), _c(0xFF90A4AE)],
  'documentos': [_c(0xFF6D4C41), _c(0xFFA1887F)],
  'acao_documento': [_c(0xFF4E342E), _c(0xFF8D6E63)],
  'whatsapp_gestao': [_c(0xFF558B2F), _c(0xFF9CCC65)],
  'supervisor': [_c(0xFF6A1B9A), _c(0xFFAB47BC)],
  'ideias': [_c(0xFFC79100), _c(0xFFFFC107)],
  'proposicoes': [_c(0xFF5E35B1), _c(0xFF9575CD)],
  'projetos_lei': [_c(0xFF0277BD), _c(0xFF4FC3F7)],
  'legislativo': [_c(0xFFB71C1C), _c(0xFFE57373)],
  'emendas': [_c(0xFF2E7D32), _c(0xFF66BB6A)],
  'acao_destinacao': [_c(0xFF1B5E20), _c(0xFF43A047)],
  'financas': [_c(0xFF00838F), _c(0xFF26C6DA)],
  'acao_despesa': [_c(0xFF006064), _c(0xFF00ACC1)],
  'usuarios': [_c(0xFF827717), _c(0xFFC0CA33)],
  'auditoria': [_c(0xFF455A64), _c(0xFF78909C)],
  'configuracoes': [_c(0xFF616161), _c(0xFF9E9E9E)],
};

const _padrao = [Color(0xFF3949AB), Color(0xFF7986CB)];

/// Gradiente do atalho [id] (padrao indigo se desconhecido).
List<Color> coresDoAtalho(String id) => coresAtalhos[id] ?? _padrao;

/// Cor de identidade (a mais escura do gradiente).
Color corDoAtalho(String id) => coresDoAtalho(id).first;

/// Detalhe de cor do cabecalho de cada secao dos modulos.
Color corDaSecao(String titulo) => switch (titulo) {
  'PRINCIPAL' => const Color(0xFF1976D2),
  'COMUNICAÇÃO' => const Color(0xFF25D366),
  'ANÁLISE' => const Color(0xFF7E57C2),
  'ADMINISTRAÇÃO' => const Color(0xFF78909C),
  _ => const Color(0xFF3949AB),
};
