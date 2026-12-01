import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../providers/documentos_providers.dart';

/// "Abrir PDF" de um documento já gravado (ex.: o ofício de um encaminhamento).
class BotaoPdfDocumento extends ConsumerWidget {
  const BotaoPdfDocumento({super.key, required this.documentoId});
  final int documentoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PdfAcaoButton(
    rotulo: 'Abrir PDF do ofício',
    nomeArquivo: 'documento-$documentoId.pdf',
    gerar: () => ref.read(documentosDataSourceProvider).baixarPdf(documentoId),
  );
}
