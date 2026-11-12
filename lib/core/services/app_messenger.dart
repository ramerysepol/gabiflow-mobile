import 'package:flutter/material.dart';

/// SnackBars fora de contexto de widget (ex.: serviços de push).
abstract final class AppMessenger {
  static final chave = GlobalKey<ScaffoldMessengerState>();

  static void mostrar(String texto) {
    chave.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }
}
