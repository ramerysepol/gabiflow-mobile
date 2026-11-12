// Mensagem clara para 403 nas rotas protegidas por permissao no servidor.
import 'gestao_http.dart';

/// Executa [f]; um 403 vira texto explicando qual permissao falta.
Future<T> comMensagem403<T>(Future<T> Function() f, String permissao) async {
  try {
    return await f();
  } on GestaoErro catch (e) {
    if (e.status == 403) {
      throw GestaoErro(
        'Seu perfil não tem a permissão "$permissao" para esta tela. '
        'Peça a um administrador para liberar.',
        status: 403,
      );
    }
    rethrow;
  }
}
