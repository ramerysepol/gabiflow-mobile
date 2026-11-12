import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/departamento_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/departamentos_providers.dart';
import '../widgets/departamento_card.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';
import 'departamento_form_page.dart';
import 'departamento_membros_page.dart';

/// Departamentos (web: /dashboard/whatsapp/departments).
class DepartamentosPage extends ConsumerWidget {
  const DepartamentosPage({super.key});

  Future<void> _acao(
    BuildContext context,
    WidgetRef ref,
    Departamento d,
    AcaoDepartamento a,
  ) async {
    final ds = ref.read(departamentosDataSourceProvider);
    switch (a) {
      case AcaoDepartamento.editar:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => DepartamentoFormPage(dep: d)),
        );
      case AcaoDepartamento.membros:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => DepartamentoMembrosPage(dep: d),
          ),
        );
      case AcaoDepartamento.desativar:
        final ok = await confirmarAcao(
          context,
          titulo: 'Desativar departamento?',
          texto:
              'O departamento "${d.nome}" será desativado e seus agentes '
              'removidos dele. Conversas em andamento não serão afetadas. '
              'A desativação falha se houver conversas ativas.',
          rotulo: 'Desativar',
          perigosa: true,
        );
        if (!ok || !context.mounted) return;
        await executarComAviso(
          context,
          () => ds.desativar(d.id),
          sucesso: 'Departamento desativado',
        );
      case AcaoDepartamento.reativar:
        final ok = await confirmarAcao(
          context,
          titulo: 'Reativar departamento?',
          texto: textoReativarDepartamento(d.nome),
          rotulo: 'Reativar',
        );
        if (!ok || !context.mounted) return;
        await executarComAviso(
          context,
          () => ds.reativar(d.id),
          sucesso: 'Departamento reativado',
        );
    }
    ref.invalidate(departamentosProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.departamentos))) {
      return const SemPermissao(titulo: 'Departamentos');
    }
    final async = ref.watch(departamentosProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Departamentos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const DepartamentoFormPage(),
            ),
          );
          ref.invalidate(departamentosProvider);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo departamento'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(departamentosProvider);
          await ref
              .read(departamentosProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErroCarregar(
            erro: e,
            onTentar: () => ref.invalidate(departamentosProvider),
          ),
          data: (lista) => lista.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 120),
                    Center(child: Text('Nenhum departamento cadastrado.')),
                  ],
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH,
                    AppSpacing.md,
                    AppSpacing.screenH,
                    96,
                  ),
                  children: [
                    for (final d in lista)
                      DepartamentoCard(
                        dep: d,
                        onAcao: (a) => _acao(context, ref, d, a),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
