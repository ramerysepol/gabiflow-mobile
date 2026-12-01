import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../ia_saude/presentation/widgets/indicador_saude_ia.dart';
import '../../domain/abas_dock.dart';

/// Shell da Home — assinatura visual "Expediente": header de tinta tingido
/// pela cor do gabinete com a folha de conteúdo deslizando por cima.
///
/// - Abas raiz: header de tinta + dock.
/// - Sub-páginas (detalhe/formulário): tela cheia com o AppBar próprio,
///   sem barra duplicada.
/// - Eleitoral: mantém o AppBar próprio (chip de eleição + ações), só dock.
typedef _Aba = ({
  String rota,
  String titulo,
  (IconData, IconData, String) item,
});

const _abas = <String, _Aba>{
  'inicio': (
    rota: '/home',
    titulo: '',
    item: (Icons.home_outlined, Icons.home_rounded, 'Início'),
  ),
  'atendimento': (
    rota: '/home/atendimento',
    titulo: 'Atendimento',
    item: (Icons.chat_bubble_outline_rounded, Icons.chat_rounded, 'Chats'),
  ),
  'municipes': (
    rota: '/home/constituents',
    titulo: 'Munícipes',
    item: (Icons.people_outline_rounded, Icons.people_rounded, 'Munícipes'),
  ),
  'demandas': (
    rota: '/home/demands',
    titulo: 'Demandas',
    item: (Icons.inbox_outlined, Icons.inbox_rounded, 'Demandas'),
  ),
  'agenda': (
    rota: '/home/agenda',
    titulo: 'Agenda',
    item: (
      Icons.calendar_month_outlined,
      Icons.calendar_month_rounded,
      'Agenda',
    ),
  ),
  'eleitoral': (
    rota: '/home/eleitoral',
    titulo: 'Dados Eleitorais',
    item: (Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'Eleitoral'),
  ),
};

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Aba "Atendimento" só existe para quem tem a permissão da central.
    final temCentral =
        ref.watch(temPermissaoProvider(Permissoes.whatsappCentral)) &&
        ref.watch(moduloHabilitadoProvider(Modulos.whatsapp));

    final temAgenda = ref.watch(moduloHabilitadoProvider(Modulos.eventos));

    // Aba só aparece para quem tem a permissão de leitura do módulo (sem
    // isso a tela abriria direto num erro 403).
    final ids = abasDoDock(
      central: temCentral,
      municipes: ref.watch(temPermissaoProvider(Permissoes.eleitoresListar)),
      demandas: ref.watch(temPermissaoProvider(Permissoes.demandasListar)),
      agenda: temAgenda,
      eleitoral: ref.watch(temPermissaoProvider(Permissoes.eleitoralVer)),
    );
    final routes = [for (final id in ids) _abas[id]!.rota];
    final titles = [for (final id in ids) _abas[id]!.titulo];
    final navItems = <(IconData, IconData, String)>[
      for (final id in ids) _abas[id]!.item,
    ];

    final location = GoRouterState.of(context).uri.path;

    // Sub-app Eleitoral: tela cheia com barra propria (EleitoralShell);
    // so o "X" da Visao Geral devolve ao GabiFlow.
    if (location.startsWith('/home/eleitoral')) return _comMaterial(child);

    final rootIndex = routes.indexOf(location);

    // Sub-página (detalhe/formulário): tela cheia, sem header nem dock.
    if (rootIndex < 0) return _comMaterial(child);

    final isHome = rootIndex == 0;

    // Identidade visual por aba (cor + marca-d'água) — DNA da Central
    final cs0 = Theme.of(context).colorScheme;
    final (accent, iconeAba) = switch (titles[rootIndex]) {
      'Munícipes' => (const Color(0xFF1976D2), Icons.people_rounded),
      'Demandas' => (const Color(0xFFEF6C00), Icons.inbox_rounded),
      'Agenda' => (const Color(0xFF00897B), Icons.calendar_month_rounded),
      _ => (cs0.primary, null),
    };
    final user = ref.watch(authProvider).user;
    // Base escura "war room" (padrao da Central Eleitoral) em todo o app;
    // o accent de cada aba entra como brilho/gradiente por cima.
    final isDarkTema = Theme.of(context).brightness == Brightness.dark;
    final ink = isDarkTema ? const Color(0xFF10151F) : const Color(0xFF16213E);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ink,
        body: Column(
          children: [
            _InkHeader(
              ink: ink,
              isHome: isHome,
              title: titles[rootIndex],
              accent: accent,
              icone: iconeAba,
              userName: user?.name,
              avatarData: user?.avatar,
              onLogout: () => _confirmLogout(context, ref),
            ),
            // Folha de conteúdo sobre a tinta
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: child,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          items: navItems,
          selectedIndex: rootIndex,
          onTabSelected: (index) => context.go(routes[index]),
        ),
      ),
    );
  }

  /// Sem Scaffold (sub-paginas/Eleitoral) o Navigator perderia o ancestral
  /// Material; a aba que sai durante a transicao (ListTile/InkWell) quebrava.
  Widget _comMaterial(Widget filho) =>
      Material(type: MaterialType.transparency, child: filho);

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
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
}

// ── Header de tinta ─────────────────────────────────────────────────────────

class _InkHeader extends StatelessWidget {
  const _InkHeader({
    required this.ink,
    required this.isHome,
    required this.title,
    required this.accent,
    required this.icone,
    required this.userName,
    required this.avatarData,
    required this.onLogout,
  });

  final Color ink;
  final bool isHome;
  final String title;

  /// Cor de identidade da aba (Munícipes azul, Demandas laranja...).
  final Color accent;

  /// Marca-d'água da aba no canto do header.
  final IconData? icone;

  final String? userName;
  final String? avatarData;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(ink, accent, 0.35)!, ink],
        ),
      ),
      child: Stack(
        children: [
          // Brilho da cor de identidade no canto superior direito
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.30),
                    accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // Marca-d'água do módulo
          if (icone != null)
            Positioned(
              right: -8,
              bottom: -22,
              child: Icon(
                icone,
                size: 108,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenH,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md + (isHome ? AppSpacing.sm : 0),
              ),
              child: Row(
                children: [
                  _AvatarMenu(
                    userName: userName,
                    avatarData: avatarData,
                    onLogout: onLogout,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: isHome
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formattedDate().toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                  color: Colors.white.withValues(alpha: 0.65),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _greeting(userName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              if (icone != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    icone,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const IndicadorSaudeIa(),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    color: Colors.white.withValues(alpha: 0.9),
                    tooltip: 'Notificações',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Em breve: Notificações')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _greeting(String? name) {
    final hour = DateTime.now().hour;
    final period = hour < 12
        ? 'Bom dia'
        : hour < 18
        ? 'Boa tarde'
        : 'Boa noite';
    final firstName = name?.split(' ').first ?? 'Usuário';
    return '$period, $firstName';
  }

  String _formattedDate() {
    const weekdays = [
      'domingo',
      'segunda',
      'terça',
      'quarta',
      'quinta',
      'sexta',
      'sábado',
    ];
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    final now = DateTime.now();
    return '${weekdays[now.weekday % 7]}, ${now.day} de ${months[now.month - 1]}';
  }
}

class _AvatarMenu extends StatelessWidget {
  const _AvatarMenu({
    required this.userName,
    required this.avatarData,
    required this.onLogout,
  });

  final String? userName;
  final String? avatarData;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 48),
      tooltip: 'Conta',
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1.5,
          ),
        ),
        child: UserAvatar(
          avatarData: avatarData,
          userName: userName ?? 'Usuário',
          radius: 18,
        ),
      ),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                size: 20,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              const Text('Meu Perfil'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(
                Icons.logout,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(width: 12),
              Text(
                'Sair',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'logout') onLogout();
        if (value == 'profile') context.push('/home/perfil');
      },
    );
  }
}
