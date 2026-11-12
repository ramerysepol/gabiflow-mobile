/// Mensagens claras para os códigos de erro de /api/mobile/events.
library;

const _mensagens = <String, String>{
  'LINK_NOT_FOUND':
      'O munícipe ou a demanda escolhidos não existem mais. Escolha de novo ou remova o vínculo.',
  'INVALID_LINK':
      'O vínculo com munícipe ou demanda é inválido. Escolha de novo.',
  'INVALID_FILTER': 'Não foi possível filtrar os compromissos.',
  'INVALID_START_DATE': 'A data de início é obrigatória e precisa ser válida.',
  'INVALID_END_DATE': 'A data de término é inválida.',
  'INVALID_RECURRENCE_RULE':
      'A repetição escolhida não é válida. Ajuste o seletor de repetição e tente de novo.',
};

/// [erro] é o texto da exceção (`CODIGO: mensagem` ou só a mensagem).
String mensagemErroAgenda(Object erro) {
  final t = erro.toString().replaceFirst('Exception: ', '');
  for (final e in _mensagens.entries) {
    if (t.contains(e.key)) return e.value;
  }
  if (t.isEmpty || t.length > 160 || t.contains('DioException')) {
    return 'Não foi possível concluir. Tente novamente.';
  }
  return t;
}
