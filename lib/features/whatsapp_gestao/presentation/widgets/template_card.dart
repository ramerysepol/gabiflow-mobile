import 'package:flutter/material.dart';

import '../../domain/template_logica.dart';

Color corStatusTemplate(String s, ColorScheme cs) => switch (s) {
  'APPROVED' => const Color(0xFF16A34A),
  'PENDING' => const Color(0xFFD97706),
  'REJECTED' => cs.error,
  _ => cs.onSurfaceVariant,
};

class TemplateCard extends StatelessWidget {
  const TemplateCard({
    super.key,
    required this.t,
    required this.onTap,
    required this.onExcluir,
  });
  final TemplateMeta t;
  final VoidCallback onTap;
  final VoidCallback onExcluir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cor = corStatusTemplate(t.status, cs);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.nome,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: cor.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      rotuloStatusTemplate(t.status),
                      style: TextStyle(
                        color: cor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Excluir',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: onExcluir,
                  ),
                ],
              ),
              Text(
                '${rotuloCategoriaTemplate(t.categoria)} · ${t.idioma}',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              if (t.textoCorpo.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  t.textoCorpo,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (t.status == 'REJECTED' &&
                  (t.motivoRejeicao ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Motivo: ${t.motivoRejeicao}',
                  style: tt.bodySmall?.copyWith(color: cs.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Detalhe somente leitura: cabecalho, corpo, rodape e botoes.
void mostrarDetalheTemplate(BuildContext context, TemplateMeta t) {
  String? txt(String tipo) => t.componente(tipo)?['text']?.toString();
  final botoes = t.componente('BUTTONS')?['buttons'];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .92,
      builder: (_, sc) => ListView(
        controller: sc,
        padding: const EdgeInsets.all(20),
        children: [
          Text(t.nome, style: Theme.of(ctx).textTheme.titleLarge),
          Text(
            '${rotuloStatusTemplate(t.status)} · ${rotuloCategoriaTemplate(t.categoria)} · ${t.idioma}',
          ),
          const SizedBox(height: 16),
          if (t.componente('HEADER') != null)
            Text(
              txt('HEADER') ??
                  'Cabeçalho: ${t.componente('HEADER')!['format']}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: 6),
          Text(t.textoCorpo),
          if (txt('FOOTER') != null) ...[
            const SizedBox(height: 8),
            Text(txt('FOOTER')!, style: Theme.of(ctx).textTheme.bodySmall),
          ],
          if (botoes is List) ...[
            const SizedBox(height: 12),
            for (final b in botoes)
              if (b is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton(
                    onPressed: null,
                    child: Text('${b['text']}'),
                  ),
                ),
          ],
          if ((t.motivoRejeicao ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Motivo da rejeição: ${t.motivoRejeicao}',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ],
        ],
      ),
    ),
  );
}
