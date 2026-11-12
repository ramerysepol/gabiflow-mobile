import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/canais_logica.dart';
import '../../domain/painel_web.dart';
import '../providers/canais_providers.dart';
import 'abrir_painel_web.dart';
import 'dialogos_gestao.dart';

/// Instagram/Messenger: status, desconectar (confirmacao) e conectar, que
/// depende do OAuth do Facebook e por isso abre o painel web.
class CanalSocialCard extends ConsumerWidget {
  const CanalSocialCard({super.key, required this.canal, required this.estado});
  final CanalSocial canal;
  final EstadoCanal estado;

  Future<void> _desconectar(BuildContext c, WidgetRef ref) async {
    final ok = await confirmarAcao(
      c,
      titulo: 'Desconectar ${canal.rotulo}?',
      texto: 'O canal deixa de receber mensagens até ser conectado de novo.',
      rotulo: 'Desconectar',
      perigosa: true,
    );
    if (!ok || !c.mounted) return;
    final feito = await executarComAviso(
      c,
      () => ref.read(canaisDataSourceProvider).desconectar(canal),
      sucesso: '${canal.rotulo} desconectado',
    );
    if (feito) ref.invalidate(canaisSociaisProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  canal == CanalSocial.instagram
                      ? Icons.camera_alt_outlined
                      : Icons.messenger_outline_rounded,
                  color: cs.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        canal.rotulo,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        estado.conectado
                            ? 'Conectado${estado.nomeConta != null ? ' · ${estado.nomeConta}' : ''}'
                            : 'Não conectado',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (estado.conectado)
              OutlinedButton.icon(
                onPressed: () => _desconectar(context, ref),
                icon: const Icon(Icons.link_off_rounded),
                label: const Text('Desconectar'),
              )
            else ...[
              FilledButton.icon(
                onPressed: () => abrirPainelWeb(context, caminhoCanais),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(
                  'Conectar ${canal == CanalSocial.instagram ? 'Instagram' : 'Messenger'}',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'A autorização do Facebook/Instagram acontece no navegador (painel web).',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
