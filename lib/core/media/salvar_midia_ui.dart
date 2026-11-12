import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';

import '../network/friendly_error.dart';
import 'salvar_midia_service.dart';

/// Executa um salvamento com feedback: progresso, sucesso (com "Abrir" na
/// galeria) e erro/permissão negada (com atalho para as configurações).
Future<void> executarSalvar(
  BuildContext context,
  Future<ResultadoSalvar> Function() acao, {
  ScaffoldMessengerState? messengerProprio,
  bool mostrarProgresso = true,
}) async {
  // [messengerProprio]: usado por telas com Scaffold próprio (visualizador),
  // para o aviso aparecer POR CIMA da mídia e não na página de trás.
  final messenger = messengerProprio ?? ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  if (mostrarProgresso) {
    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 60),
        content: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Salvando...'),
          ],
        ),
      ),
    );
  }
  try {
    final r = await acao();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(r.mensagem),
        action: r.naGaleria
            ? SnackBarAction(label: 'Abrir', onPressed: Gal.open)
            : null,
      ),
    );
  } on SemPermissaoGaleria {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Sem permissão para salvar na galeria.'),
        action: SnackBarAction(
          label: 'Configurações',
          onPressed: openAppSettings,
        ),
      ),
    );
  } on GalException catch (e) {
    messenger.hideCurrentSnackBar();
    final msg = e.type == GalExceptionType.accessDenied
        ? 'Sem permissão para salvar na galeria.'
        : e.type == GalExceptionType.notEnoughSpace
        ? 'Sem espaço suficiente no aparelho.'
        : 'Não foi possível salvar este arquivo.';
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        action: e.type == GalExceptionType.accessDenied
            ? SnackBarAction(label: 'Configurações', onPressed: openAppSettings)
            : null,
      ),
    );
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
  }
}
