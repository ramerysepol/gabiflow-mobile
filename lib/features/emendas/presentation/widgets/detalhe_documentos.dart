import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/operacao_longa.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/formatacao_emendas.dart';
import '../providers/emendas_providers.dart';
import 'documento_acoes.dart';
import 'emendas_comuns.dart';
import 'sheet_anexar_documento.dart';

/// Documentos da destinação: anexar, abrir, publicar foto e remover.
class DetalheDocumentos extends ConsumerWidget {
  const DetalheDocumentos({
    super.key,
    required this.destinacaoId,
    required this.documentos,
    required this.podeEditar,
    required this.aoAlterar,
  });

  final int destinacaoId;
  final List<DocumentoEmenda> documentos;
  final bool podeEditar;
  final VoidCallback aoAlterar;

  Future<void> _executar(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() acao,
    String ok,
  ) async {
    try {
      await acao();
      aoAlterar();
      if (context.mounted) avisar(context, ok);
    } catch (e) {
      if (context.mounted) avisar(context, mensagemErroEmenda(e));
    }
  }

  Future<void> _remover(
    BuildContext context,
    WidgetRef ref,
    DocumentoEmenda doc,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remover documento?'),
        content: Text(doc.nomeOriginal),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _executar(
      context,
      ref,
      () => ref
          .read(emendasDataSourceProvider)
          .excluirDocumento(destinacaoId, doc.id),
      'Documento removido',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Documentos (${documentos.length})',
      icone: Icons.attach_file,
      acao: podeEditar
          ? TextButton.icon(
              onPressed: () async {
                final anexou = await mostrarSheetAnexarDocumento(
                  context,
                  destinacaoId: destinacaoId,
                );
                if (anexou) {
                  aoAlterar();
                  if (context.mounted) avisar(context, 'Documento anexado');
                }
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Anexar'),
            )
          : null,
      child: documentos.isEmpty
          ? const VazioCartao(
              'Nenhum documento. Ofício, nota de empenho, ordem de pagamento, termo de entrega e fotos ficam aqui.',
            )
          : Column(
              children: [
                for (final doc in documentos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      doc.ehImagem
                          ? Icons.image_outlined
                          : Icons.description_outlined,
                    ),
                    title: Text(
                      doc.nomeOriginal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      [
                        rotulo(rotuloTipoDocumentoEmenda, doc.tipo),
                        if (formatarTamanho(doc.tamanho).isNotEmpty)
                          formatarTamanho(doc.tamanho),
                        tempoRelativo(doc.criadoEm),
                        if (doc.publico) 'pública',
                      ].join(' · '),
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    onTap: () => abrirDocumentoEmenda(context, ref, doc),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        switch (v) {
                          case 'baixar':
                            baixarDocumentoEmenda(context, ref, doc);
                          case 'publicar':
                            _executar(
                              context,
                              ref,
                              () => ref
                                  .read(emendasDataSourceProvider)
                                  .alterarVisibilidade(
                                    destinacaoId,
                                    doc.id,
                                    !doc.publico,
                                  ),
                              doc.publico
                                  ? 'Documento ocultado'
                                  : 'Documento publicado',
                            );
                          case 'remover':
                            _remover(context, ref, doc);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'baixar',
                          child: Text('Baixar / compartilhar'),
                        ),
                        if (podeEditar && (doc.ehImagem || doc.tipo == 'foto'))
                          PopupMenuItem(
                            value: 'publicar',
                            child: Text(
                              doc.publico ? 'Tornar privada' : 'Tornar pública',
                            ),
                          ),
                        if (podeEditar)
                          const PopupMenuItem(
                            value: 'remover',
                            child: Text('Remover'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
