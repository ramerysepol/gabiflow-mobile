import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../../whatsapp/presentation/widgets/whatsapp_send_sheet.dart';
import '../../../data/models/constituent_model.dart';

// ─── WhatsApp: enviar pelo gabinete ou abrir o aplicativo ───────────────────

Future<void> opcoesWhatsApp(
  BuildContext context,
  ConstituentModel c, {
  required bool temGabinete,
}) async {
  final phone = c.whatsapp ?? c.telefone;
  if (phone == null || phone.replaceAll(RegExp(r'\D'), '').isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Munícipe sem telefone cadastrado')),
    );
    return;
  }

  // Sem permissão da central não há o que escolher: abre direto o WhatsApp
  // do aparelho, sem oferecer um caminho que terminaria em "sem permissão".
  if (!temGabinete) {
    await abrirContato(
      context,
      phone,
      (clean) => Uri.parse('https://wa.me/55$clean'),
      externo: true,
    );
    return;
  }

  final escolha = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(
              Icons.forward_to_inbox_rounded,
              color: Color(0xFF128C7E),
            ),
            title: const Text('Enviar pelo gabinete'),
            subtitle: const Text(
              'Mensagem livre ou template (Meta / Z-API), com registro',
            ),
            onTap: () => Navigator.of(ctx).pop('gabinete'),
          ),
          ListTile(
            leading: const Icon(
              Icons.open_in_new_rounded,
              color: Color(0xFF25D366),
            ),
            title: const Text('Abrir no WhatsApp'),
            subtitle: const Text('Conversa direta pelo seu aparelho'),
            onTap: () => Navigator.of(ctx).pop('abrir'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
  );

  if (escolha == null || !context.mounted) return;
  if (escolha == 'gabinete') {
    await WhatsAppSendSheet.show(context, c);
  } else {
    await abrirContato(
      context,
      phone,
      (clean) => Uri.parse('https://wa.me/55$clean'),
      externo: true,
    );
  }
}

// ─── Abrir contato com guarda (sem telefone → aviso; falha → aviso) ─────────

Future<void> abrirContato(
  BuildContext context,
  String? phone,
  Uri Function(String clean) montarUri, {
  bool externo = false,
}) async {
  if (phone == null || phone.replaceAll(RegExp(r'\D'), '').isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Munícipe sem telefone cadastrado')),
    );
    return;
  }
  final clean = phone.replaceAll(RegExp(r'\D'), '');
  try {
    final ok = await launchUrl(
      montarUri(clean),
      mode: externo
          ? LaunchMode.externalApplication
          : LaunchMode.platformDefault,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o aplicativo')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o aplicativo')),
      );
    }
  }
}
