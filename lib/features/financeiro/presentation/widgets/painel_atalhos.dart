import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';

/// Atalhos do painel (cada um so com a permissao que a tela exige).
class PainelAtalhos extends ConsumerWidget {
  const PainelAtalhos({
    super.key,
    required this.competencia,
    required this.onDespesa,
    required this.onReceita,
  });

  final String competencia;
  final VoidCallback onDespesa;
  final VoidCallback onReceita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    bool tem(String p) => ref.watch(temPermissaoProvider(p));
    final criar = tem(Permissoes.financasCriar);
    final ver = tem(Permissoes.financasVer);
    final editar = tem(Permissoes.financasEditar);
    final config = tem(Permissoes.financasConfig);
    Widget botao(IconData i, String r, String rota) => OutlinedButton.icon(
      onPressed: () => context.push(rota),
      icon: Icon(i),
      label: Text(r),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (criar)
          FilledButton.icon(
            onPressed: onDespesa,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Despesa'),
          ),
        if (criar)
          OutlinedButton.icon(
            onPressed: onReceita,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Receita'),
          ),
        botao(
          Icons.list_alt_rounded,
          'Lançamentos',
          '/home/financeiro/lancamentos?competencia=$competencia',
        ),
        if (ver && editar)
          botao(
            Icons.lock_outline_rounded,
            'Fechar mês',
            '/home/financeiro/prestacoes?competencia=$competencia',
          ),
        if (ver && !editar)
          botao(
            Icons.fact_check_outlined,
            'Prestações',
            '/home/financeiro/prestacoes?competencia=$competencia',
          ),
        if (ver)
          botao(
            Icons.business_outlined,
            'Fornecedores',
            '/home/financeiro/fornecedores',
          ),
        if (ver)
          botao(
            Icons.table_chart_outlined,
            'Orçamento',
            '/home/financeiro/orcamento',
          ),
        if (config)
          botao(
            Icons.settings_outlined,
            'Configurações',
            '/home/financeiro/configuracoes',
          ),
      ],
    );
  }
}
