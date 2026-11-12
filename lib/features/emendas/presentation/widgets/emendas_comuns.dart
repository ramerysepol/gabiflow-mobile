// Componentes visuais reutilizados nas telas de Emendas.

import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/formatacao_emendas.dart';

/// Cartão de seção: título, subtítulo opcional, ação à direita e conteúdo.
class CartaoSecao extends StatelessWidget {
  const CartaoSecao({
    super.key,
    required this.titulo,
    required this.child,
    this.icone,
    this.subtitulo,
    this.acao,
  });

  final String titulo;
  final String? subtitulo;
  final IconData? icone;
  final Widget? acao;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icone != null) ...[
                  Icon(icone, size: 18, color: cs.primary),
                  const SizedBox(width: 6),
                ],
                Expanded(child: Text(titulo, style: tt.titleSmall)),
                if (acao != null) acao!,
              ],
            ),
            if (subtitulo != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitulo!,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Pílula colorida (status, área, origem...).
class PilulaEmenda extends StatelessWidget {
  const PilulaEmenda({
    super.key,
    required this.texto,
    required this.cor,
    this.icone,
  });

  final String texto;
  final Color cor;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 12, color: cor),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: cor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChipStatusEmenda extends StatelessWidget {
  const ChipStatusEmenda(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) => PilulaEmenda(
    texto: rotulo(rotuloStatusDestinacao, status),
    cor: Color(corDoStatus(status)),
  );
}

class ChipAreaEmenda extends StatelessWidget {
  const ChipAreaEmenda(this.area, {super.key});
  final String area;

  @override
  Widget build(BuildContext context) => PilulaEmenda(
    texto: rotulo(rotuloArea, area),
    cor: Color(corDaArea(area)),
  );
}

/// Barra empilhada empenhado/liquidado/pago sobre o valor total.
class BarraExecucao extends StatelessWidget {
  const BarraExecucao({
    super.key,
    required this.total,
    required this.segmentos,
  });

  final double total;
  final List<SegmentoExecucao> segmentos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in segmentos)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  child: Text(
                    s.rotulo,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: LinearProgressIndicator(
                      value: total <= 0 ? 0 : (s.valor / total).clamp(0, 1),
                      minHeight: 8,
                      color: Color(s.cor),
                      backgroundColor: cs.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 92,
                  child: Text(
                    formatarMoedaCompacta(s.valor),
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Erro com botão de nova tentativa.
class EstadoErroEmenda extends StatelessWidget {
  const EstadoErroEmenda({
    super.key,
    required this.mensagem,
    required this.aoTentar,
  });

  final String mensagem;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: cs.error),
            const SizedBox(height: 8),
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: aoTentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Texto pequeno de estado vazio dentro de um cartão.
class VazioCartao extends StatelessWidget {
  const VazioCartao(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Center(
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}
