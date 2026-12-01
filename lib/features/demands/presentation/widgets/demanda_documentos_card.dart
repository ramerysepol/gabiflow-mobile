import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../data/models/documento_model.dart';
import '../../domain/documento_logica.dart';
import '../providers/documentos_providers.dart';

/// "Documentos" da demanda. Some sozinho quando não há itens (ou a consulta
/// falha, p.ex. sem permissão): é informação acessória.
class DemandaDocumentosCard extends ConsumerWidget {
  const DemandaDocumentosCard({
    super.key,
    required this.demandaId,
    this.embutido = false,
  });
  final int demandaId;

  /// Dentro de uma seção recolhível: sem título nem espaçamento próprio.
  final bool embutido;

  static String _data(DateTime? d) {
    if (d == null) return '';
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(d.day)}/${dois(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista =
        ref.watch(documentosDaDemandaProvider(demandaId)).valueOrNull ??
        const <DocumentoResumo>[];
    if (lista.isEmpty && !embutido) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final itens = [
      for (final d in lista)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(d.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                rotuloTipoDocumento(d.tipo),
                if (d.numero != null) 'nº ${d.numero}',
                _data(d.criadoEm),
              ].where((e) => e.isNotEmpty).join(' · '),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            trailing: PdfAcaoButton(
              tooltip: 'Abrir PDF',
              nomeArquivo: 'documento-${d.id}.pdf',
              gerar: () =>
                  ref.read(documentosDataSourceProvider).baixarPdf(d.id),
            ),
          ),
        ),
    ];
    if (embutido) return Column(children: itens);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Documentos (${lista.length})', style: tt.titleSmall),
          const SizedBox(height: 8),
          ...itens,
        ],
      ),
    );
  }
}
