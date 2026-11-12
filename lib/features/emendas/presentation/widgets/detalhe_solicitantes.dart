import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/destinacao_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

/// Quem pediu: demanda (abre no app), munícipe (ficha e WhatsApp), liderança.
class DetalheSolicitantes extends StatelessWidget {
  const DetalheSolicitantes({super.key, required this.d});

  final DestinacaoResumo d;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final s = d.solicitante;
    final wa = linkWhatsApp(s?.telefone);
    return CartaoSecao(
      titulo: 'Quem pediu',
      icone: Icons.groups_outlined,
      child: Column(
        children: [
          if (d.demanda == null && s == null)
            const VazioCartao('Pedido do gabinete, sem solicitante vinculado.'),
          if (d.demanda != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.assignment_outlined),
              title: Text(
                d.demanda!.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text('Demanda ${d.demanda!.protocolo}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/home/demands/${d.demanda!.id}'),
            ),
          if (s != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(s.nome),
              subtitle: Text(
                '${s.tipo == 'lideranca' ? 'Liderança' : 'Munícipe'}'
                '${s.telefone != null ? ' · ${s.telefone}' : ' · sem telefone'}',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              onTap: s.tipo == 'eleitor'
                  ? () => context.push('/home/constituents/${s.id}')
                  : null,
              trailing: wa == null
                  ? null
                  : IconButton.filledTonal(
                      tooltip: 'Conversar no WhatsApp',
                      icon: const Icon(Icons.chat),
                      onPressed: () => launchUrl(
                        Uri.parse(wa),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
