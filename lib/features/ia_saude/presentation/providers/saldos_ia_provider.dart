import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/saldo_ia.dart';
import 'saude_ia_provider.dart';

/// Chaves e saldos para o cartão "Créditos da IA". Erro (404 de servidor sem
/// a atualização, rede...) chega como `AsyncError`; o cartão mostra
/// "indisponível" sem quebrar a tela.
final saldosIaProvider = FutureProvider.autoDispose<List<ChaveSaldoIa>>(
  (ref) => ref.watch(iaSaudeRepositorioProvider).saldos(),
);
