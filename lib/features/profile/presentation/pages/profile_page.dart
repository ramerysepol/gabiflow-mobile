import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/constants/env_config.dart';
import '../../../configuracoes/domain/entradas_hub.dart';
import '../../domain/permissoes_perfil.dart';
import '../widgets/bloco_perfil.dart';

import '../../../../core/services/storage_service.dart';
import '../../../../core/theme/limpeza_sessao_provider.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Perfil do usuário logado — hub de configurações (ordem do painel web):
/// conta, preferências, documentos, agenda e sessão.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tinta = isDark ? const Color(0xFF10151F) : const Color(0xFF16213E);
    final cs = Theme.of(context).colorScheme;
    final podeParlamentar =
        ref.watch(temAlgumaPermissaoProvider([PermissoesPerfil.identidade])) &&
        ref.watch(temPermissaoProvider(PermissoesPerfil.dadosParlamentar));
    final podeAgenda = ref.watch(
      temPermissaoProvider(PermissoesPerfil.googleCalendar),
    );
    // Só mostra a linha se ao menos UMA entrada do hub abre de verdade
    // (permissão do hub + a que a própria página exige).
    final minhasPermissoes = ref.watch(permissoesProvider);
    final podeConfigGabinete = entradasConfiguracoes.any(
      (e) => e.liberadaPara(minhasPermissoes),
    );

    return Scaffold(
      backgroundColor: cs.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 240,
            backgroundColor: tinta,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [tinta, Color.lerp(tinta, cs.primary, 0.35)!],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 2,
                          ),
                        ),
                        child: UserAvatar(
                          avatarData: user?.avatar,
                          userName: user?.name ?? 'Usuário',
                          radius: 42,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user?.name ?? 'Usuário',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                SecaoPerfil(
                  titulo: 'CONTA',
                  children: [
                    LinhaPerfil(
                      icone: Icons.badge_outlined,
                      rotulo: 'Papel',
                      valor: _papelBonito(user?.role),
                    ),
                    LinhaPerfil(
                      icone: Icons.apartment_rounded,
                      rotulo: 'Gabinete',
                      valor: user?.tenant ?? user?.tenantId ?? '—',
                    ),
                    if ((user?.telefone ?? '').isNotEmpty)
                      LinhaPerfil(
                        icone: Icons.phone_outlined,
                        rotulo: 'Telefone',
                        valor: user!.telefone!,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SecaoPerfil(
                  titulo: 'CONTA E PREFERÊNCIAS',
                  children: [
                    AcaoPerfil(
                      icone: Icons.person_outline_rounded,
                      rotulo: 'Editar perfil',
                      descricao: 'Nome, e-mail e foto',
                      onTap: () => context.push('/home/perfil/editar'),
                    ),
                    AcaoPerfil(
                      icone: Icons.lock_outline_rounded,
                      rotulo: 'Senha',
                      descricao: 'Alterar a senha de acesso',
                      onTap: () => context.push('/home/perfil/senha'),
                    ),
                    AcaoPerfil(
                      icone: Icons.palette_outlined,
                      rotulo: 'Aparência',
                      descricao: 'Modo claro/escuro e cor do tema',
                      onTap: () => context.push('/home/perfil/aparencia'),
                    ),
                  ],
                ),
                if (podeParlamentar || podeAgenda) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SecaoPerfil(
                    titulo: 'DOCUMENTOS E AGENDA',
                    children: [
                      if (podeParlamentar)
                        AcaoPerfil(
                          icone: Icons.account_balance_outlined,
                          rotulo: 'Dados do Parlamentar',
                          descricao:
                              'Cabeçalho dos documentos e vínculo com o TSE',
                          onTap: () => context.push('/home/perfil/parlamentar'),
                        ),
                      if (podeAgenda)
                        AcaoPerfil(
                          icone: Icons.event_available_outlined,
                          rotulo: 'Google Calendar',
                          descricao: 'Sincronizar a agenda com o Google',
                          onTap: () =>
                              context.push('/home/agenda/configuracao'),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SecaoPerfil(
                  titulo: 'SESSÃO',
                  children: [
                    AcaoPerfil(
                      icone: Icons.swap_horiz_rounded,
                      rotulo: 'Trocar de gabinete',
                      descricao: 'Sair e acessar outro gabinete',
                      onTap: () => _trocarGabinete(context, ref),
                    ),
                    AcaoPerfil(
                      icone: Icons.logout_rounded,
                      rotulo: 'Sair',
                      descricao: 'Encerrar a sessão neste aparelho',
                      destrutiva: true,
                      onTap: () => _sair(context, ref),
                    ),
                  ],
                ),
                if (podeConfigGabinete) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SecaoPerfil(
                    titulo: 'GABINETE',
                    children: [
                      AcaoPerfil(
                        icone: Icons.tune_rounded,
                        rotulo: 'Configurações do gabinete',
                        descricao:
                            'Segurança, IA, regimentos, etiquetas e QR Code',
                        onTap: () => context.push('/home/configuracoes'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: TextButton.icon(
                    onPressed: _abrirPainelWeb,
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text(
                      'Outras configurações ficam no painel web',
                    ),
                  ),
                ),
                Center(
                  child: FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snap) => Text(
                      snap.hasData
                          ? 'GabiFlow ${snap.data!.version} (${snap.data!.buildNumber})'
                          : 'GabiFlow',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _papelBonito(String? role) {
    switch (role) {
      case 'admin':
        return 'Administrador';
      case 'assessor':
        return 'Assessor';
      case 'atendente':
        return 'Atendente';
      default:
        return role ?? '—';
    }
  }

  Future<void> _abrirPainelWeb() async {
    final config = await StorageService.getTenantConfig();
    final sub = config?['subdomain'] as String?;
    if (sub == null || sub.isEmpty) return;
    await launchUrl(
      Uri.parse(EnvConfig.getTenantUrl(sub)),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _sair(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar saída'),
        content: const Text('Deseja realmente sair do aplicativo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Sair',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go('/');
    }
  }

  Future<void> _trocarGabinete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Trocar de Gabinete'),
        content: const Text(
          'Ao trocar de gabinete, você será desconectado. Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      // Remove o push do gabinete antigo com a sessão ainda válida e só
      // então limpa a autenticação (logout) e o tenant.
      await ref.read(authProvider.notifier).logout();
      await StorageService.clearSecureStorage();
      await ref.read(limpezaDeSessaoProvider)();
      if (context.mounted) context.go('/tenant-setup');
    }
  }
}
