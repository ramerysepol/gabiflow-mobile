import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_model.dart';
import 'agendar_visita_sheet.dart';
import 'contato_municipe.dart';

/// Botões de ação rápida do topo da ficha (WhatsApp, Ligar) e atalhos
/// (nova demanda, enviar documento, agendar visita).
class AcoesFicha extends ConsumerWidget {
  const AcoesFicha({super.key, required this.c});
  final ConstituentModel c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final podeAgendar = ref.watch(temPermissaoProvider(Permissoes.agendaCriar));
    final podeDocumento = ref.watch(
      temPermissaoProvider(Permissoes.documentosCriar),
    );
    final nome = Uri.encodeQueryComponent(c.nome);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _Botao(
                icone: Icons.chat_rounded,
                rotulo: 'WhatsApp',
                onTap: () => opcoesWhatsApp(
                  context,
                  c,
                  temGabinete: ref.read(
                    temPermissaoProvider(Permissoes.whatsappCentral),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Botao(
                icone: Icons.phone_rounded,
                rotulo: 'Ligar',
                cor: cs.primary,
                onTap: () => abrirContato(
                  context,
                  c.telefone ?? c.whatsapp,
                  (clean) => Uri.parse('tel:+55$clean'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _Botao(
                icone: Icons.assignment_outlined,
                rotulo: 'Nova demanda',
                onTap: () =>
                    context.push('/home/demands/new?eleitorId=${c.id}'),
              ),
            ),
            if (podeDocumento) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _Botao(
                  icone: Icons.note_add_rounded,
                  rotulo: 'Documento',
                  onTap: () => context.push(
                    '/home/documentos/novo?constituentId=${c.id}'
                    '&constituentName=$nome',
                  ),
                ),
              ),
            ],
            if (podeAgendar) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _Botao(
                  icone: Icons.event_available_rounded,
                  rotulo: 'Agendar visita',
                  onTap: () => agendarVisita(context, ref, c),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao({
    required this.icone,
    required this.rotulo,
    required this.onTap,
    this.cor,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      icon: Icon(icone, size: 18, color: cor),
      label: Text(
        rotulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}
