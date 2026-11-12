import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/arrasto_acesso_rapido_controller.dart';

/// Faixa "Remover" no rodape da area de conteudo: so aparece enquanto um
/// atalho do Acesso rapido esta sendo arrastado.
class ZonaRemover extends ConsumerWidget {
  const ZonaRemover({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.watch(arrastoAcessoRapidoProvider);
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!(ctrl.origem?.doAcesso ?? false)) {
          return const Positioned(left: 0, top: 0, child: SizedBox.shrink());
        }
        final cs = Theme.of(context).colorScheme;
        final sobre = ctrl.sobreRemover;
        return Positioned(
          left: 16,
          right: 16,
          bottom: 12,
          child: IgnorePointer(
            child: AnimatedContainer(
              key: ctrl.removerKey,
              duration: const Duration(milliseconds: 120),
              height: 56,
              decoration: BoxDecoration(
                color: sobre ? cs.error : cs.errorContainer,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(blurRadius: 10, color: Color(0x33000000)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.delete_outline_rounded,
                    color: sobre ? cs.onError : cs.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    sobre ? 'Solte para remover' : 'Remover',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: sobre ? cs.onError : cs.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 150.ms),
          ),
        );
      },
    );
  }
}
