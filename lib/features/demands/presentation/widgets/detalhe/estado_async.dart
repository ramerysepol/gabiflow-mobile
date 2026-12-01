import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/network/friendly_error.dart';

/// Resumo de uma linha de um bloco que carrega por conta própria:
/// "Carregando…", mensagem de erro curta, vazio ou o resumo dos dados.
String resumoAsync<T>(
  AsyncValue<List<T>> a, {
  required String vazio,
  required String Function(int n) comDados,
}) => a.when(
  loading: () => 'Carregando…',
  error: (_, __) => 'Não foi possível carregar',
  data: (l) => l.isEmpty ? vazio : comDados(l.length),
);

/// Corpo de um bloco recolhível com estados de carregando, erro (com "Tentar
/// de novo") e vazio; com dados chama [dados].
class CorpoAsync<T> extends StatelessWidget {
  const CorpoAsync({
    super.key,
    required this.valor,
    required this.vazio,
    required this.aoTentarDeNovo,
    required this.dados,
  });

  final AsyncValue<List<T>> valor;
  final String vazio;
  final VoidCallback aoTentarDeNovo;
  final Widget Function(List<T> itens) dados;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return valor.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mensagemAmigavel(e), style: tt.bodySmall),
          TextButton.icon(
            onPressed: aoTentarDeNovo,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Tentar de novo'),
          ),
        ],
      ),
      data: (l) => l.isEmpty
          ? Text(
              vazio,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          : dados(l),
    );
  }
}
