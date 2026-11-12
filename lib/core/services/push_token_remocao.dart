import '../network/api_client.dart';
import 'logger_service.dart';

/// DELETE do token de push no servidor: até 2 tentativas, timeout curto.
Future<void> removerTokenNoServidor(ApiClient api, String token) async {
  for (var tentativa = 1; tentativa <= 2; tentativa++) {
    try {
      await api
          .delete<dynamic>(
            '/api/mobile/notificacoes/token',
            data: {'token': token},
          )
          .timeout(const Duration(seconds: 5));
      return;
    } catch (e, st) {
      if (tentativa == 2) {
        LoggerService.e('Falha ao remover token de push no servidor', e, st);
      }
    }
  }
}
