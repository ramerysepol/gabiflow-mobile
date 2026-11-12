import 'package:flutter/material.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/tipo_proposicao.dart';

/// Cor do texto e do fundo para cada tom, respeitando claro/escuro.
({Color fg, Color bg}) coresDoTom(BuildContext context, TomVisual tom) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  switch (tom) {
    case TomVisual.sucesso:
      return escuro
          ? (fg: AppColors.successDark, bg: AppColors.successContainerDark)
          : (fg: AppColors.successLight, bg: AppColors.successContainerLight);
    case TomVisual.aviso:
      return escuro
          ? (fg: AppColors.warningDark, bg: AppColors.warningContainerDark)
          : (fg: AppColors.warningLight, bg: AppColors.warningContainerLight);
    case TomVisual.perigo:
      return escuro
          ? (fg: AppColors.dangerDark, bg: AppColors.dangerContainerDark)
          : (fg: AppColors.dangerLight, bg: AppColors.dangerContainerLight);
    case TomVisual.info:
      return escuro
          ? (fg: AppColors.infoDark, bg: AppColors.infoContainerDark)
          : (fg: AppColors.infoLight, bg: AppColors.infoContainerLight);
    case TomVisual.destaque:
      return escuro
          ? (fg: const Color(0xFFC4B5FD), bg: const Color(0xFF2E1065))
          : (fg: const Color(0xFF6D28D9), bg: const Color(0xFFEDE9FE));
    case TomVisual.neutro:
      final cs = Theme.of(context).colorScheme;
      return (fg: cs.onSurfaceVariant, bg: cs.surfaceContainerHighest);
  }
}

class PilulaTom extends StatelessWidget {
  const PilulaTom(this.texto, this.tom, {super.key});
  final String texto;
  final TomVisual tom;

  @override
  Widget build(BuildContext context) {
    final c = coresDoTom(context, tom);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: c.fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Cartao com titulo (e icone opcional) e conteudo.
class CartaoSecao extends StatelessWidget {
  const CartaoSecao({
    super.key,
    required this.titulo,
    required this.child,
    this.icone,
    this.tom,
  });

  final String titulo;
  final Widget child;
  final IconData? icone;
  final TomVisual? tom;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = tom == null ? null : coresDoTom(context, tom!);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: c?.fg.withValues(alpha: 0.4) ?? cs.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icone != null) ...[
                  Icon(icone, size: 18, color: c?.fg ?? cs.onSurfaceVariant),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// Lista com marcadores simples.
class ListaMarcadores extends StatelessWidget {
  const ListaMarcadores(this.itens, {super.key});
  final List<String> itens;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final i in itens)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('•  '),
              Expanded(child: Text(i)),
            ],
          ),
        ),
    ],
  );
}

/// "Rotulo: valor" com o rotulo em negrito.
class CampoTexto extends StatelessWidget {
  const CampoTexto(this.rotulo, this.valor, {super.key});
  final String rotulo;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    if (valor == null || valor!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$rotulo: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: valor),
          ],
        ),
      ),
    );
  }
}

class EstadoErro extends StatelessWidget {
  const EstadoErro({super.key, required this.erro, required this.aoTentar});
  final Object erro;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            erro is String ? erro as String : mensagemAmigavel(erro),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: aoTentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
          ),
        ],
      ),
    ),
  );
}

class BannerErro extends StatelessWidget {
  const BannerErro(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = coresDoTom(context, TomVisual.perigo);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: c.fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto, style: TextStyle(color: c.fg)),
          ),
        ],
      ),
    );
  }
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String confirmar = 'Confirmar',
  bool perigoso = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: perigoso
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}
