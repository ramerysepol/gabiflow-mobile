// Resultado da mudança de status. O servidor grava o status e SÓ DEPOIS envia
// o aviso de WhatsApp: se o aviso falha, a resposta é erro (409/502), mas o
// status JÁ mudou. A tela trata isso como sucesso com aviso.

import '../../demands/data/datasources/erro_api.dart';

/// Resultado de [mostrarSheetMudarStatus]: o status foi alterado; [aviso]
/// traz a mensagem quando o WhatsApp não foi entregue.
class ResultadoMudarStatus {
  const ResultadoMudarStatus({this.aviso});
  final String? aviso;
}

const _codigosAvisoFalho = {
  'FORA_DA_JANELA_24H',
  'SEM_DESTINATARIO',
  'WHATSAPP_FALHA',
};

/// True se o erro significa "status alterado, mas o aviso não foi entregue".
bool statusAlteradoMasAvisoFalhou(Object bruto) {
  // 502 WHATSAPP_FALHA chega como DioException (5xx) com o envelope no corpo.
  final erro = ErroApi.traduzir(bruto);
  if (erro is! ErroApi) return false;
  if (erro.mensagem.trimLeft().startsWith('Status alterado')) return true;
  return _codigosAvisoFalho.contains(erro.codigo) &&
      (erro.status == 409 || erro.status == 502);
}
