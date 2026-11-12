import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../demands/data/models/demanda_model.dart';
import '../../../demands/presentation/widgets/seletores/seletor_responsavel.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

/// Ações da destinação, cada uma escondida sem a permissão correspondente.
class DetalheAcoes extends ConsumerWidget {
  const DetalheAcoes({
    super.key,
    required this.d,
    required this.responsaveis,
    required this.aoResponsavel,
    required this.aoMudarStatus,
    required this.aoEditar,
    required this.aoExcluir,
    required this.aoGerarOficio,
  });

  final DestinacaoResumo d;
  final List<PessoaOpcao> responsaveis;
  final ValueChanged<int?> aoResponsavel;
  final VoidCallback aoMudarStatus;
  final VoidCallback aoEditar;
  final VoidCallback aoExcluir;
  final VoidCallback aoGerarOficio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final podeExcluir = ref.watch(
      temPermissaoProvider(Permissoes.emendasExcluir),
    );
    final podeLancar = ref.watch(
      temPermissaoProvider(Permissoes.financasCriar),
    );
    final atual = d.responsavel == null
        ? null
        : DemandaPessoa(id: d.responsavel!.id, nome: d.responsavel!.nome);
    return CartaoSecao(
      titulo: 'Ações',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (podeEditar)
            SeletorResponsavel(
              responsaveis: [
                for (final r in responsaveis)
                  DemandaPessoa(id: r.id, nome: r.nome),
              ],
              selecionado: atual,
              rotuloNenhum: 'Ninguém ainda',
              aoAlterar: (p) => aoResponsavel(p?.id),
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(d.responsavel?.nome ?? 'Ninguém ainda'),
              subtitle: const Text('Responsável'),
            ),
          if (podeEditar) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: aoMudarStatus,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Mudar status'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: aoEditar,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar dados'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: aoGerarOficio,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Gerar ofício de indicação'),
            ),
          ],
          if (podeLancar) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => context.push(urlLancarDespesaVinculada(d.id)),
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: const Text('Lançar despesa vinculada'),
            ),
          ],
          if (podeExcluir) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: aoExcluir,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Excluir destinação'),
            ),
          ],
        ],
      ),
    );
  }
}
