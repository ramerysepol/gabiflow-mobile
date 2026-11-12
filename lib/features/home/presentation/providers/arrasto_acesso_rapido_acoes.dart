import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/acesso_rapido_selecao.dart';
import '../../domain/arrasto_acesso_rapido.dart';
import 'acesso_rapido_provider.dart';
import 'dica_arrasto_provider.dart';

/// Grava o resultado de um arrasto (preservando os atalhos ocultos por
/// permissao) e avisa quando o limite recusou a insercao.
Future<void> aplicarResultadoArrasto(
  WidgetRef ref,
  BuildContext context,
  ResultadoArrasto r,
) async {
  unawaited(ref.read(dicaArrastoProvider.notifier).marcarUsada());
  if (r.recusa == MotivoRecusaArrasto.limite) {
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(const SnackBar(content: Text(avisoLimiteArrasto)));
    return;
  }
  if (!r.mudou) return;
  final secoes = ref.read(secoesAcessoRapidoProvider);
  final salvos = ref.read(acessoRapidoProvider).ids;
  final ocultos = idsOcultos(salvos, secoes);
  await ref
      .read(acessoRapidoProvider.notifier)
      .salvar(comOcultos(r.ids, ocultos));
}
