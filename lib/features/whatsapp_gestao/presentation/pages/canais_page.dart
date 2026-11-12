import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/canais_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/canais_providers.dart';
import '../providers/numeros_providers.dart';
import '../widgets/canal_social_card.dart';
import '../widgets/chat_site_card.dart';
import '../widgets/gestao_comuns.dart';

final _subdominioProvider = FutureProvider.autoDispose<String>((ref) async {
  final c = await StorageService.getTenantConfig();
  return (c?['subdomain'] as String?) ?? '';
});

/// Canais de atendimento (web: settings/channels).
class CanaisPage extends ConsumerWidget {
  const CanaisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.canais))) {
      return const SemPermissao(titulo: 'Canais');
    }
    final async = ref.watch(canaisSociaisProvider);
    final numeros = ref.watch(numerosGabineteProvider);
    final sub = ref.watch(_subdominioProvider).valueOrNull ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Canais de atendimento')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(canaisSociaisProvider);
          ref.invalidate(numerosGabineteProvider);
          await ref
              .read(canaisSociaisProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.chat_rounded),
                title: const Text('WhatsApp Business'),
                subtitle: Text(
                  numeros.maybeWhen(
                    data: (l) => '${l.length} número(s) conectado(s)',
                    orElse: () => 'Gerencie os números na tela de Números',
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/home/whatsapp-gestao/numeros'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            async.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SizedBox(
                height: 200,
                child: ErroCarregar(
                  erro: e,
                  onTentar: () => ref.invalidate(canaisSociaisProvider),
                ),
              ),
              data: (c) => Column(
                children: [
                  CanalSocialCard(
                    canal: CanalSocial.instagram,
                    estado: c.instagram,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CanalSocialCard(
                    canal: CanalSocial.messenger,
                    estado: c.messenger,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ChatSiteCard(subdominio: sub),
          ],
        ),
      ),
    );
  }
}
