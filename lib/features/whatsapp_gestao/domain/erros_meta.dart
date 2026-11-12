// Traducao dos erros da Meta para portugues (subconjunto de traduzirErroMeta
// em lib/campaigns/campaign-utils.ts, os casos que mais aparecem nos logs).

String traduzirErroMeta(String? erro) {
  if (erro == null || erro.isEmpty) return '';
  final l = erro.toLowerCase();
  bool tem(String t) => l.contains(t);

  if (tem('business eligibility payment issue')) {
    return 'Problema de pagamento na conta Meta Business';
  }
  if (tem('spam rate limit hit')) return 'Limite de spam atingido - aguarde';
  if (tem('rate limit')) return 'Limite de envios por minuto atingido';
  if (tem('too many messages sent'))
    return 'Muitas mensagens enviadas - aguarde';
  if (tem('number of parameters does not match')) {
    return 'Quantidade de variáveis incorreta no template';
  }
  if (tem('parameter format does not match')) {
    return 'Formato das variáveis não corresponde ao template';
  }
  if (tem('invalid parameter')) return 'Parâmetro inválido no template';
  if (tem('required parameter is missing')) {
    return 'Parâmetro obrigatório ausente no template';
  }
  if (tem('template') && tem('paused')) return 'Template pausado pela Meta';
  if (tem('template') && tem('not found'))
    return 'Template não encontrado na Meta';
  if (tem('message undeliverable')) {
    return 'Número não possui WhatsApp ou está bloqueado';
  }
  if (tem('recipient phone number not in allowed')) {
    return 'Número não está na lista permitida (sandbox)';
  }
  if (tem('not valid whatsapp') ||
      tem('number is not a valid whatsapp number')) {
    return 'Número não tem conta WhatsApp ativa';
  }
  if (tem('incapable of receiving'))
    return 'Número não aceita mensagens via API';
  if (tem('invalid') && tem('phone')) return 'Número de telefone inválido';
  if (tem('numero invalido')) return 'Número de telefone inválido';
  if (tem('temporarily blocked') || tem('account has been locked')) {
    return 'Conta WhatsApp bloqueada temporariamente pela Meta (violação de políticas)';
  }
  if (tem('spam')) return 'Mensagem bloqueada por spam';
  if (tem('blocked') || tem('blacklist'))
    return 'Número bloqueou este remetente';
  if (tem('re-engagement')) {
    return 'Necessário reengajamento - janela de 24h expirada';
  }
  if (tem('healthy ecosystem engagement')) {
    return 'Meta bloqueou o envio: destinatário recebe muitas mensagens de marketing';
  }
  if (tem('stop receiving marketing messages')) {
    return 'Destinatário optou por não receber mensagens de marketing';
  }
  if (tem('part of an experiment')) {
    return 'Número em experimento da Meta - não recebe mensagens de empresas no momento';
  }
  if (tem('message expired') || (tem('ttl') && tem('expired'))) {
    return 'Mensagem expirou antes de ser entregue';
  }
  if (tem('access token')) {
    return 'Token de acesso inválido ou expirado - reconecte a conta Meta';
  }
  if (tem('does not have permission'))
    return 'Aplicativo sem permissão na conta Meta';
  if (tem('media') && (tem('upload') || tem('download'))) {
    return 'Falha ao processar a mídia da mensagem';
  }
  if (tem('message failed to send')) return 'Falha ao enviar mensagem';
  if (tem('timeout')) return 'Tempo limite excedido ao enviar';
  if (tem('internally') || tem('something went wrong')) {
    return 'Erro interno da Meta - tente novamente';
  }
  if (tem('service temporarily unavailable') || tem('service unavailable')) {
    return 'Serviço da Meta temporariamente indisponível - tente novamente';
  }
  return erro;
}
