/// Como interpretar cada bloco de `data.panel` junto de `panel.widgets`.
enum EstadoBloco {
  /// Sem permissao de widget: nao mostrar nada.
  oculto,

  /// Tinha permissao mas o servidor nao devolveu o bloco: erro + tentar de novo.
  erro,

  /// Bloco presente, vazio ou nao.
  presente,
}

/// Regra do contrato: bloco null + widget false = esconder;
/// null + widget true = erro; qualquer valor nao nulo (inclusive lista vazia)
/// = presente.
EstadoBloco estadoDoBloco({
  required bool widgetLiberado,
  required Object? bloco,
}) {
  if (bloco != null) return EstadoBloco.presente;
  return widgetLiberado ? EstadoBloco.erro : EstadoBloco.oculto;
}
