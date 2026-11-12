// Abre o painel web do gabinete no navegador do aparelho.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/storage_service.dart';
import '../../domain/painel_web.dart';
import 'dialogos_gestao.dart';

Future<void> abrirPainelWeb(BuildContext context, String caminho) async {
  final config = await StorageService.getTenantConfig();
  final uri = montarUrlPainel(config?['subdomain'] as String?, caminho);
  if (uri == null) {
    if (context.mounted) {
      avisar(
        context,
        'Não foi possível identificar o endereço do gabinete.',
        erro: true,
      );
    }
    return;
  }
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    avisar(context, 'Não foi possível abrir o navegador.', erro: true);
  }
}
