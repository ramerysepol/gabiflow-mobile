/// Rota de "Nova demanda" aberta a partir de uma conversa do WhatsApp.
/// Com munícipe vinculado à conversa, leva `eleitorId` para a demanda já
/// nascer ligada a ele.
String rotaNovaDemandaDaConversa({
  required int conversationId,
  String? texto,
  int? constituentId,
}) => Uri(
  path: '/home/demands/new',
  queryParameters: {
    'conversationId': '$conversationId',
    if (constituentId != null) 'eleitorId': '$constituentId',
    if (texto != null) 'texto': texto,
  },
).toString();
