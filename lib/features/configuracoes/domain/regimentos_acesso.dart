/// Enviar e excluir regimentos: o servidor (/api/ai/rag/upload e DELETE de
/// /api/ai/rag/documentos) só aceita o papel admin ou master, independente de
/// qualquer permissão. A tela espelha isso para não mostrar botão que dá 403.
bool podeGerirRegimentos(String? papel) {
  final p = papel?.toLowerCase();
  return p == 'admin' || p == 'master';
}
