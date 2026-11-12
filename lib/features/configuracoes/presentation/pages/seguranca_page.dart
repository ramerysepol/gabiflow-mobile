import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/permissoes_config.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';
import '../widgets/seguranca_papeis_aba.dart';
import '../widgets/seguranca_usuarios_aba.dart';

/// Configurações → Segurança: permissões por papel e por usuário.
/// Exige `users:edit` (hub web) e `settings:security` (página web) — o servidor valida de novo em cada rota.
class SegurancaPage extends ConsumerWidget {
  const SegurancaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liberado =
        ref.watch(temPermissaoProvider(PermissoesConfig.usuariosEditar)) &&
        ref.watch(temPermissaoProvider(PermissoesConfig.seguranca));
    if (!liberado) {
      return const SemPermissao(titulo: 'Segurança');
    }
    final pendente = ref.watch(papeisPendentesProvider);
    return PopScope(
      canPop: !pendente,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final sair = await confirmar(
          context,
          titulo: 'Sair sem salvar?',
          conteudo: const Text(
            'Há alterações de papéis que ainda não foram salvas. '
            'Se sair agora, elas serão perdidas.',
          ),
          rotuloConfirmar: 'Sair',
          destrutivo: true,
        );
        if (sair && context.mounted) Navigator.of(context).pop();
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Segurança'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Usuários'),
                Tab(text: 'Papéis'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [SegurancaUsuariosAba(), SegurancaPapeisAba()],
          ),
        ),
      ),
    );
  }
}
