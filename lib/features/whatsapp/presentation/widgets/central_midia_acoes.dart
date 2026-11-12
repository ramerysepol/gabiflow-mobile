import 'package:flutter/material.dart';

import '../../../../core/media/salvar_midia_service.dart';
import '../../../../core/media/salvar_midia_ui.dart';
import '../../../../core/network/friendly_error.dart';

/// Menu (long press) com "Salvar" e "Compartilhar" para áudio e documento.
Future<void> mostrarMenuSalvarMidia(
  BuildContext context, {
  required String url,
  String? nome,
  String? mime,
}) {
  final servico = SalvarMidiaService();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.download_rounded),
            title: const Text('Salvar'),
            onTap: () {
              Navigator.pop(sheetContext);
              executarSalvar(
                context,
                () => servico.salvarUrl(url, nome: nome, mime: mime),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.share_rounded),
            title: const Text('Compartilhar'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final m = ScaffoldMessenger.of(context);
              try {
                await servico.compartilharUrl(url, nome: nome, mime: mime);
              } catch (e) {
                m.showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
              }
            },
          ),
        ],
      ),
    ),
  );
}
