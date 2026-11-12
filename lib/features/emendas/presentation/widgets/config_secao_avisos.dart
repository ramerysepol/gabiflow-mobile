import 'package:flutter/material.dart';

import '../../domain/config_logica.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

/// Avisos pelo WhatsApp a quem pediu: chave geral e modelo por status.
class ConfigSecaoAvisos extends StatelessWidget {
  const ConfigSecaoAvisos({
    super.key,
    required this.r,
    required this.somenteLeitura,
    required this.aoMudar,
  });

  final RascunhoConfig r;
  final bool somenteLeitura;
  final VoidCallback aoMudar;

  @override
  Widget build(BuildContext context) {
    return CartaoSecao(
      titulo: 'Avisos pelo WhatsApp a quem pediu',
      icone: Icons.chat_outlined,
      subtitulo:
          'Modelo sugerido ao mudar o status; o atendente sempre pode editar antes de enviar. Opt-out do munícipe é respeitado.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sugerir aviso ao mudar status'),
            subtitle: const Text(
              'Também usado pela importação automática quando ela avança o status.',
            ),
            value: r.avisarMunicipe,
            onChanged: somenteLeitura
                ? null
                : (v) {
                    r.avisarMunicipe = v;
                    aoMudar();
                  },
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final v in variaveisAviso.entries)
                Tooltip(
                  message: v.value,
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(v.key, style: const TextStyle(fontSize: 11)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final s in statusComAviso) ...[
            Row(children: [const Text('Ao mover para '), ChipStatusEmenda(s)]),
            const SizedBox(height: 6),
            TextFormField(
              key: ValueKey('msg-$s'),
              initialValue: r.mensagens[s] ?? '',
              enabled: !somenteLeitura,
              minLines: 3,
              maxLines: 8,
              maxLength: 2000,
              onChanged: (v) {
                r.mensagens[s] = v;
                aoMudar();
              },
              decoration: const InputDecoration(
                hintText: 'Vazio: não sugere mensagem neste status.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
