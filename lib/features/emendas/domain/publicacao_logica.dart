// Publicar destinação, ofício por IA e importação: corpos e textos puros.

import '../data/models/config_modelos.dart';

/// Corpo do POST /publicar: título/descrição só vão se preenchidos.
Map<String, dynamic> corpoPublicar({
  required bool publica,
  required String titulo,
  required String descricao,
}) => {
  'publica': publica,
  if (titulo.trim().isNotEmpty) 'tituloPublico': titulo.trim(),
  if (descricao.trim().isNotEmpty) 'descricaoPublica': descricao.trim(),
};

/// O texto público digitado difere do que está salvo?
bool textoPublicoAlterado({
  required String titulo,
  required String descricao,
  String? tituloSalvo,
  String? descricaoSalva,
}) => titulo != (tituloSalvo ?? '') || descricao != (descricaoSalva ?? '');

/// Corpo do POST /oficio-indicacao: campos vazios ficam de fora.
Map<String, dynamic> corpoOficio({
  String destinatario = '',
  String cargo = '',
  String instrucoes = '',
}) => {
  if (destinatario.trim().isNotEmpty) 'destinatario': destinatario.trim(),
  if (cargo.trim().isNotEmpty) 'cargoDestinatario': cargo.trim(),
  if (instrucoes.trim().isNotEmpty) 'instrucoes': instrucoes.trim(),
};

/// "Ofício nº 12/2026 gerado e anexado à destinação."
String textoOficioGerado(String numero) =>
    'Ofício${numero.isEmpty ? '' : ' nº $numero'} gerado e anexado à destinação.';

/// Resumo de uma importação concluída (ou da falha).
String resumoImportacao(ImportacaoEmendas i) => i.erro != null
    ? 'Importação com erro: ${i.erro}'
    : 'Importação concluída: ${i.registrosLidos} lidos · '
          '${i.destinacoesNovas} novas · ${i.destinacoesAtualizadas} atualizadas';
