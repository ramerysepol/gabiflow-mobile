import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/integracoes_providers.dart';
import '../providers/numeros_providers.dart';
import '../widgets/meta_numeros_card.dart';
import '../widgets/numeros_lista_card.dart';
import '../widgets/zapi_conexao_card.dart';

/// Numeros e conexao (web: settings/whatsapp-credentials + channels).
class NumerosPage extends ConsumerWidget {
  const NumerosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.credenciais))) {
      return const SemPermissao(titulo: 'Números e conexão');
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Números e conexão')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(numerosGabineteProvider);
          ref.invalidate(statusZapiProvider);
          ref.invalidate(numerosMetaBrutosProvider);
          await ref
              .read(numerosGabineteProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: const [
            NumerosListaCard(),
            SizedBox(height: AppSpacing.md),
            ZapiConexaoCard(),
            SizedBox(height: AppSpacing.md),
            MetaNumerosCard(),
          ],
        ),
      ),
    );
  }
}
