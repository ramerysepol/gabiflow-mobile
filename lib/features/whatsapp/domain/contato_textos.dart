// Textos e regras do painel do contato (ContactDetails.tsx +
// whatsapp-optout-toggle.tsx da central web).

/// "1 demanda registrada" / "3 demandas registradas".
String textoDemandasRegistradas(int n) =>
    '$n demanda${n != 1 ? 's' : ''} registrada${n != 1 ? 's' : ''}';

/// Somente digitos do telefone para o link wa.me (vazio => sem link).
String telefoneParaWaMe(String telefone) =>
    telefone.replaceAll(RegExp(r'\D'), '');

/// Confirmacao antes de alterar o opt-out (mesmos textos da web).
String confirmacaoOptOut({required bool bloqueadoAtualmente}) =>
    bloqueadoAtualmente
    ? 'Desbloquear este contato? Ele voltará a receber mensagens por WhatsApp.'
    : 'Bloquear este contato? Ele deixará de receber templates, campanhas e mensagens automáticas.';

/// Tooltip/descricao do estado de opt-out. [desde] ja formatada (dd/MM/aaaa).
String descricaoOptOut({
  required bool bloqueado,
  String? desde,
  String? template,
}) {
  if (!bloqueado) return 'Recebe mensagens por WhatsApp';
  return 'Pediu para não receber mensagens'
      '${desde != null ? ' em $desde' : ''}'
      '${template != null && template.isNotEmpty ? ' (template $template)' : ''}';
}

/// Cidade junto do bairro: "Pituba, Salvador".
String bairroCidade(String? bairro, String? cidade) {
  final b = bairro?.trim() ?? '';
  if (b.isEmpty) return '';
  final c = cidade?.trim() ?? '';
  return c.isEmpty ? b : '$b, $c';
}
