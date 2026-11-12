import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/documento_vocab.dart';
import '../../data/documento_modelos.dart';

/// Cartão de um documento na lista.
class CartaoDocumento extends StatelessWidget {
  const CartaoDocumento({
    super.key,
    required this.doc,
    required this.aoAbrir,
    this.trailing,
  });
  final DocumentoLinha doc;
  final VoidCallback aoAbrir;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final meta = [
      rotuloTipo(doc.tipo),
      if (doc.numero != null) 'nº ${doc.numero}',
      if (doc.criadoEm != null) formatarData(doc.criadoEm),
      if (rotuloStatus(doc.status).isNotEmpty) rotuloStatus(doc.status),
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: aoAbrir,
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          foregroundColor: cs.onPrimaryContainer,
          child: const Icon(Icons.description_outlined),
        ),
        title: Text(doc.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            meta,
            if (doc.demandaTitulo != null) 'Demanda: ${doc.demandaTitulo}',
          ].join('\n'),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        isThreeLine: doc.demandaTitulo != null,
        trailing: trailing,
      ),
    );
  }
}
