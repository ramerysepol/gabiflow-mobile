import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../providers/documentos_providers.dart';

/// Tela de sucesso após salvar: número do documento e "Abrir PDF".
class DemandaDocumentoSucesso extends ConsumerWidget {
  const DemandaDocumentoSucesso({
    super.key,
    required this.id,
    required this.numero,
  });
  final int id;
  final String numero;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle_outline, size: 56, color: Colors.green),
          const SizedBox(height: 12),
          Text(
            'Documento salvo',
            textAlign: TextAlign.center,
            style: tt.titleLarge,
          ),
          Text(
            'Número $numero',
            textAlign: TextAlign.center,
            style: tt.bodyMedium,
          ),
          const SizedBox(height: 24),
          PdfAcaoButton(
            rotulo: 'Abrir PDF',
            nomeArquivo: 'documento-$numero.pdf'.replaceAll('/', '-'),
            gerar: () => ref.read(documentosDataSourceProvider).baixarPdf(id),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
  }
}
