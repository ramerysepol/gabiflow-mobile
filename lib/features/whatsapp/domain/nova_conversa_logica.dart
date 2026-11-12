// Regras puras da "Nova conversa": aviso sobre a mensagem inicial e texto de
// erro legivel. Sem Flutter para poder ser testado direto.
import 'package:dio/dio.dart';

import '../../../core/network/friendly_error.dart';

/// Aviso a mostrar depois de criar a conversa, ou nulo quando nao ha o que
/// avisar. [dados] e' o `data` da resposta do POST /conversations; o servidor
/// novo devolve `mensagemInicial: {enviada, motivo, mensagem}`. Servidor antigo
/// ignora o campo `initialMessage` e nao devolve nada: nesse caso, se o
/// usuario escreveu uma mensagem, ela nao foi enviada e o aviso diz isso.
String? avisoMensagemInicial(
  Map<String, dynamic> dados, {
  required bool pediuMensagem,
}) {
  if (!pediuMensagem) return null;
  final r = dados['mensagemInicial'];
  if (r is! Map) {
    return 'Conversa criada, mas não foi possível confirmar o envio da '
        'mensagem inicial. Confira no chat.';
  }
  if (r['enviada'] == true) return null;
  final doServidor = '${r['mensagem'] ?? ''}'.trim();
  final motivo = switch ('${r['motivo'] ?? ''}') {
    'JANELA_FECHADA' =>
      '${doServidor.isEmpty ? 'a janela de 24 h está fechada' : doServidor.replaceAll(RegExp(r'\.$'), '')}. '
          'Para iniciar o contato, use um modelo aprovado',
    'OPT_OUT' =>
      doServidor.isEmpty
          ? 'este número pediu para não receber mensagens'
          : doServidor,
    _ => doServidor.isEmpty ? 'falha no envio' : doServidor,
  };
  return 'Conversa criada, mas a mensagem inicial não foi enviada: ${motivo.replaceAll(RegExp(r'\.$'), '')}.';
}

/// Texto de erro para o usuario: sem o prefixo "Exception: " e sem corpo
/// tecnico de DioException.
String textoErroNovaConversa(Object erro) {
  if (erro is DioException) return mensagemAmigavel(erro);
  var t = erro.toString().trim();
  for (final p in const ['Exception: ', 'Exception:']) {
    if (t.startsWith(p)) {
      t = t.substring(p.length).trim();
      break;
    }
  }
  return t.isEmpty ? 'Não foi possível criar a conversa.' : t;
}
