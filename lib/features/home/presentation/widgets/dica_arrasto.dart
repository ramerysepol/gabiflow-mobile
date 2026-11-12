import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/dica_arrasto.dart';
import '../providers/dica_arrasto_provider.dart';

/// Dica discreta abaixo do titulo "MODULOS" (so nas primeiras vezes).
class DicaArrasto extends ConsumerWidget {
  const DicaArrasto({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(dicaArrastoProvider).mostrar) {
      return const SizedBox.shrink();
    }
    final cor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.touch_app_rounded, size: 15, color: cor),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              textoDicaArrasto,
              style: TextStyle(fontSize: 11.5, color: cor),
            ),
          ),
        ],
      ),
    );
  }
}
