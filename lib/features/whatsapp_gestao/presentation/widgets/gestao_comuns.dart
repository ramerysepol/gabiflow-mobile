// Pecas visuais compartilhadas pelas telas de gestao do WhatsApp.
import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_http.dart';

typedef ItemKpi = (String rotulo, String valor, IconData icone, Color cor);

/// Grade 2 colunas de KPIs.
class KpiGrade extends StatelessWidget {
  const KpiGrade({super.key, required this.itens});
  final List<ItemKpi> itens;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.8,
      children: [
        for (final (rotulo, valor, icone, cor) in itens)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(icone, size: 18, color: cor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      valor,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Cartao com titulo para agrupar um bloco da tela.
class CartaoSecao extends StatelessWidget {
  const CartaoSecao({
    super.key,
    required this.titulo,
    required this.child,
    this.acao,
  });
  final String titulo;
  final Widget child;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (acao != null) acao!,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}

/// Texto neutro para blocos sem dados no periodo.
class SemDados extends StatelessWidget {
  const SemDados([this.texto = 'Sem dados no período.', Key? key])
    : super(key: key);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Erro de carregamento com botao de nova tentativa.
class ErroCarregar extends StatelessWidget {
  const ErroCarregar({super.key, required this.erro, required this.onTentar});
  final Object erro;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 44),
          const SizedBox(height: AppSpacing.md),
          Text(textoErro(erro), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: onTentar,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    ),
  );
}

/// Barra horizontal proporcional (rotulo, valor, barra).
class LinhaBarra extends StatelessWidget {
  const LinhaBarra({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.maximo,
    this.texto,
    this.cor,
    this.rodape,
  });
  final String rotulo;
  final num valor;
  final num maximo;
  final String? texto;
  final Color? cor;

  /// Linha pequena opcional abaixo da barra.
  final String? rodape;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(rotulo, overflow: TextOverflow.ellipsis)),
              Text(
                texto ?? '$valor',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: maximo <= 0 ? 0 : (valor / maximo).clamp(0, 1).toDouble(),
              minHeight: 7,
              color: cor ?? cs.primary,
              backgroundColor: cs.surfaceContainerHighest,
            ),
          ),
          if (rodape != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                rodape!,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chips de escolha unica (periodo, status).
class ChipsEscolha<T> extends StatelessWidget {
  const ChipsEscolha({
    super.key,
    required this.valores,
    required this.atual,
    required this.rotulo,
    required this.onMudou,
  });
  final List<T> valores;
  final T atual;
  final String Function(T) rotulo;
  final ValueChanged<T> onMudou;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final v in valores)
        ChoiceChip(
          label: Text(rotulo(v)),
          selected: v == atual,
          onSelected: (_) => onMudou(v),
        ),
    ],
  );
}
