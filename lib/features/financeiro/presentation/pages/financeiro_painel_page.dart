import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/competencia.dart';
import '../../../../core/theme/design_tokens.dart';
import '../providers/financeiro_providers.dart';
import '../widgets/fin_estados.dart';
import '../widgets/painel_alertas_vencimentos.dart';
import '../widgets/painel_atalhos.dart';
import '../widgets/painel_ceap_card.dart';
import '../widgets/painel_evolucao.dart';
import '../widgets/painel_verba_card.dart';
import '../widgets/seletor_competencia.dart';

/// Painel de Finanças: saldo por verba/rubrica, alertas, vencimentos e evolução.
class FinanceiroPainelPage extends ConsumerStatefulWidget {
  const FinanceiroPainelPage({super.key});

  @override
  ConsumerState<FinanceiroPainelPage> createState() => _PainelState();
}

class _PainelState extends ConsumerState<FinanceiroPainelPage> {
  String _competencia = competenciaDe();

  Future<void> _recarregar() async {
    ref.invalidate(saldoProvider(_competencia));
    ref.invalidate(evolucaoProvider(_competencia));
    try {
      await ref.read(saldoProvider(_competencia).future);
    } catch (_) {}
  }

  void _novo(String tipo) => context.push(
    '/home/financeiro/lancamentos/novo?tipo=$tipo&competencia=$_competencia',
  );

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Finanças');
    }
    final podeConfig = ref.watch(
      temPermissaoProvider(Permissoes.financasConfig),
    );
    final saldo = ref.watch(saldoProvider(_competencia));
    final evolucao = ref.watch(evolucaoProvider(_competencia));
    return Scaffold(
      appBar: AppBar(title: const Text('Finanças')),
      body: RefreshIndicator(
        onRefresh: _recarregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SeletorCompetencia(
              competencia: _competencia,
              onMudou: (c) => setState(() => _competencia = c),
            ),
            const SizedBox(height: 8),
            PainelAtalhos(
              competencia: _competencia,
              onDespesa: () => _novo('despesa'),
              onReceita: () => _novo('receita'),
            ),
            const SizedBox(height: 12),
            saldo.when(
              loading: () => const FinCarregando(),
              error: (e, _) => SizedBox(
                height: 260,
                child: FinErro(
                  erro: e,
                  onTentar: () => ref.invalidate(saldoProvider(_competencia)),
                ),
              ),
              data: (s) => s.verbas.isEmpty
                  ? SizedBox(
                      height: 280,
                      child: FinVazio(
                        titulo: 'Nenhuma verba ativa',
                        descricao: podeConfig
                            ? 'Cadastre as verbas do gabinete e suas rubricas nas configurações de Finanças.'
                            : 'Peça a quem administra as Finanças para cadastrar as verbas do gabinete.',
                        icone: Icons.account_balance_wallet_outlined,
                        acao: podeConfig
                            ? FilledButton.icon(
                                onPressed: () => context.push(
                                  '/home/financeiro/configuracoes',
                                ),
                                icon: const Icon(Icons.settings_outlined),
                                label: const Text('Abrir configurações'),
                              )
                            : null,
                      ),
                    )
                  : Column(
                      children: [
                        for (final v in s.verbas) ...[
                          PainelVerbaCard(verba: v, competencia: _competencia),
                          const SizedBox(height: 12),
                        ],
                        PainelAlertas(
                          alertas: s.alertas,
                          competencia: _competencia,
                        ),
                        const SizedBox(height: 12),
                        PainelVencimentos(itens: s.vencimentos),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            PainelCeapCard(competencia: _competencia),
            evolucao.when(
              loading: () => const FinCarregando(blocos: 1, altura: 220),
              error: (e, _) => FinCartao(
                child: FinErro(
                  erro: e,
                  onTentar: () =>
                      ref.invalidate(evolucaoProvider(_competencia)),
                ),
              ),
              data: (m) => PainelEvolucao(meses: m, competencia: _competencia),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
