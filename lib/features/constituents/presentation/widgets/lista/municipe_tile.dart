import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_model.dart';
import '../../../domain/nivel_apoio.dart';

// ── Tile com swipe ───────────────────────────────────────────────────────────

class MunicipeTile extends StatelessWidget {
  const MunicipeTile({
    super.key,
    required this.constituent,
    required this.index,
    this.modoSelecao = false,
    this.selecionado = false,
    this.onToggleSelecao,
  });

  final ConstituentModel constituent;
  final int index;

  /// Seleção múltipla (envio WhatsApp): long-press inicia; em modo seleção o
  /// toque alterna em vez de abrir o detalhe.
  final bool modoSelecao;
  final bool selecionado;
  final VoidCallback? onToggleSelecao;

  bool get _temSelos =>
      (constituent.nivelApoio ?? '').isNotEmpty ||
      constituent.voluntario ||
      constituent.tags.isNotEmpty;

  String _initials(String nome) {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first.characters.first}${parts.last.characters.first}'
          .toUpperCase();
    }
    return nome.isNotEmpty ? nome.characters.first.toUpperCase() : '?';
  }

  // Cor estável por pessoa (estilo WhatsApp): o mesmo nome sempre ganha a
  // mesma cor, e a lista fica viva em vez de monocromática.
  static const _paletaAvatar = [
    Color(0xFF1976D2),
    Color(0xFF388E3C),
    Color(0xFF7B1FA2),
    Color(0xFFEF6C00),
    Color(0xFF00897B),
    Color(0xFFD84315),
    Color(0xFF3949AB),
    Color(0xFFC2185B),
  ];

  Color _corAvatar(String nome) =>
      _paletaAvatar[nome.hashCode.abs() % _paletaAvatar.length];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey(constituent.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async => false, // nunca apaga; só revela ações
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.phone_rounded, color: cs.primary),
              onPressed: () =>
                  _call(constituent.telefone ?? constituent.whatsapp),
            ),
            IconButton(
              icon: Icon(Icons.chat_rounded, color: cs.primary),
              onPressed: () =>
                  _openWhatsApp(constituent.whatsapp ?? constituent.telefone),
            ),
          ],
        ),
      ),
      child: Card(
        margin: EdgeInsets.zero,
        color: selecionado ? cs.primaryContainer.withValues(alpha: 0.45) : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onLongPress: onToggleSelecao,
          onTap: () {
            if (modoSelecao) {
              onToggleSelecao?.call();
              return;
            }
            context.push('/home/constituents/${constituent.id}');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selecionado
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _corAvatar(constituent.nome),
                              _corAvatar(
                                constituent.nome,
                              ).withValues(alpha: 0.75),
                            ],
                          ),
                    color: selecionado ? cs.primary : null,
                  ),
                  alignment: Alignment.center,
                  child: selecionado
                      // Avatar vira check quando selecionado (estilo WhatsApp)
                      ? Icon(Icons.check_rounded, color: cs.onPrimary, size: 24)
                      : Text(
                          _initials(constituent.nome),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        constituent.nome,
                        style: Theme.of(context).textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                              constituent.bairro,
                              constituent.cidade,
                              constituent.telefone,
                            ]
                            .where((e) => e != null && e.trim().isNotEmpty)
                            .join(' · '),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_temSelos) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if ((constituent.nivelApoio ?? '').isNotEmpty)
                              _SeloApoioMini(nivel: constituent.nivelApoio!),
                            if (constituent.voluntario)
                              const _SeloVoluntarioMini(),
                            ...constituent.tags
                                .take(3)
                                .map((t) => TagChipMunicipe(label: t)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (constituent.whatsapp != null ||
                    constituent.telefone != null)
                  Material(
                    color: const Color(0xFF25D366).withValues(alpha: 0.14),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _openWhatsApp(
                        constituent.whatsapp ?? constituent.telefone,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(
                          Icons.chat_rounded,
                          color: Color(0xFF128C7E),
                          size: 18,
                        ),
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _call(String? phone) {
    if (phone == null) return;
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    launchUrl(Uri.parse('tel:+55$clean'));
  }

  void _openWhatsApp(String? phone) {
    if (phone == null) return;
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    launchUrl(
      Uri.parse('https://wa.me/55$clean'),
      mode: LaunchMode.externalApplication,
    );
  }
}

class TagChipMunicipe extends StatelessWidget {
  const TagChipMunicipe({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: cs.onSecondaryContainer),
      ),
    );
  }
}

class _SeloApoioMini extends StatelessWidget {
  const _SeloApoioMini({required this.nivel});

  final String nivel;

  @override
  Widget build(BuildContext context) {
    final cor = switch (tomDoNivelApoio(nivel)) {
      TomApoio.alto => Colors.green,
      TomApoio.medio => Colors.orange,
      TomApoio.baixo => Colors.deepOrange,
      TomApoio.oposicao => Colors.red,
      TomApoio.neutro => Colors.blueGrey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        rotuloNivelApoio(nivel),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cor.shade800,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SeloVoluntarioMini extends StatelessWidget {
  const _SeloVoluntarioMini();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.volunteer_activism_rounded,
            size: 11,
            color: cs.onTertiaryContainer,
          ),
          const SizedBox(width: 3),
          Text(
            'Voluntário',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: cs.onTertiaryContainer),
          ),
        ],
      ),
    );
  }
}
