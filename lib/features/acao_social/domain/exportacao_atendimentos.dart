// Parametros de GET /api/expresso-saude/atendimentos/export.

enum FormatoExportacao {
  csv('csv', 'CSV'),
  xlsx('xlsx', 'Excel');

  const FormatoExportacao(this.codigo, this.rotulo);
  final String codigo;
  final String rotulo;
}

Map<String, String> consultaExportacao({
  required String eventoId,
  String? especialidadeId,
  required FormatoExportacao formato,
}) => {
  'evento_id': eventoId,
  if (especialidadeId != null && especialidadeId.isNotEmpty)
    'especialidade_id': especialidadeId,
  'format': formato.codigo,
};
