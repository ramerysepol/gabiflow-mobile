import 'alerta_ia.dart';

/// Como o alerta aparece para este usuário.
enum ModoAlertaIa {
  /// Nada a mostrar.
  nenhum,

  /// Quem configura a IA: faixa com detalhes, folha e ações.
  completo,

  /// Quem só recebe `pior`: aviso compacto, sem ações.
  simples,
}

ModoAlertaIa modoDoAlerta(SaudeIa s) {
  if (s.completa) {
    return s.alertas.isEmpty ? ModoAlertaIa.nenhum : ModoAlertaIa.completo;
  }
  return s.pior.eCritica ? ModoAlertaIa.simples : ModoAlertaIa.nenhum;
}
