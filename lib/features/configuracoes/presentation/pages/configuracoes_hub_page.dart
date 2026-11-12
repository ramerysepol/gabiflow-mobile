import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../profile/presentation/widgets/bloco_perfil.dart';
import '../../domain/entradas_hub.dart';

const _icones = <String, IconData>{
  '/home/configuracoes/seguranca': Icons.shield_outlined,
  '/home/configuracoes/etiquetas': Icons.label_outline_rounded,
  '/home/configuracoes/qrcode': Icons.qr_code_2_rounded,
  '/home/configuracoes/ia': Icons.memory_rounded,
  '/home/configuracoes/regimentos': Icons.menu_book_outlined,
};

/// Hub de Configurações do gabinete: cada entrada só aparece com a mesma
/// permissão que o hub web exige.
class ConfiguracoesHubPage extends ConsumerWidget {
  const ConfiguracoesHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minhas = ref.watch(permissoesProvider);
    final visiveis = entradasConfiguracoes
        .where((e) => e.liberadaPara(minhas))
        .toList();
    if (visiveis.isEmpty)
      return const SemPermissao(titulo: 'Configurações do gabinete');

    final grupos = <String>[];
    for (final e in visiveis) {
      if (!grupos.contains(e.grupo)) grupos.add(e.grupo);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações do gabinete')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          for (final g in grupos) ...[
            SecaoPerfil(
              titulo: g,
              children: [
                for (final e in visiveis.where((e) => e.grupo == g))
                  AcaoPerfil(
                    icone: _icones[e.rota] ?? Icons.settings_outlined,
                    rotulo: e.titulo,
                    descricao: e.descricao,
                    onTap: () => context.push(e.rota),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ),
    );
  }
}
