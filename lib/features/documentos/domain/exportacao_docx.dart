// Mensagem da exportação em Word. Servidor sem suporte (versão antiga)
// responde 400 FORMATO_INDISPONIVEL com texto sobre ".docx" indisponível.

const mensagemDocxIndisponivel =
    'Exportação em Word ainda não disponível neste servidor';

String mensagemExportacaoDocx(String mensagemDoServidor) {
  final m = mensagemDoServidor.toLowerCase();
  if (m.contains('formato_indisponivel') ||
      (m.contains('docx') && m.contains('dispon'))) {
    return mensagemDocxIndisponivel;
  }
  return mensagemDoServidor;
}
