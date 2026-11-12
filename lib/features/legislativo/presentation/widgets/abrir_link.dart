import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre um link http(s) fora do app; avisa se nao conseguir.
Future<void> abrirLink(BuildContext context, String? url) async {
  final uri = Uri.tryParse(url ?? '');
  final ok = uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  var abriu = false;
  if (ok) {
    try {
      abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
  if (!abriu && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o link.')),
    );
  }
}
