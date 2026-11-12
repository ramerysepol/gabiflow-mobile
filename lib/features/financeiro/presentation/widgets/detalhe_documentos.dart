import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/media/visualizador_midia_tela.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_providers.dart';
import 'escolher_anexo.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';
import 'fin_sheet.dart';

/// Documentos do lancamento: abrir, anexar (camera, galeria, arquivo) e remover.
class DetalheDocumentos extends ConsumerStatefulWidget {
  const DetalheDocumentos({
    super.key,
    required this.d,
    required this.podeEditar,
    required this.exigeComprovante,
  });

  final LancamentoDetalhe d;
  final bool podeEditar;
  final bool exigeComprovante;

  @override
  ConsumerState<DetalheDocumentos> createState() => _DocumentosState();
}

class _DocumentosState extends ConsumerState<DetalheDocumentos> {
  bool _ocupado = false;

  Future<void> _executar(Future<void> Function() acao, String ok) async {
    setState(() => _ocupado = true);
    try {
      await acao();
      if (!mounted) return;
      financeiroAtualizado(ref, lancamentoId: widget.d.id);
      avisar(context, ok);
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _abrir(DocumentoFinanceiro doc) async {
    setState(() => _ocupado = true);
    try {
      final arq = await ref
          .read(lancamentosDataSourceProvider)
          .baixarDocumento(widget.d.id, doc);
      if (!mounted) return;
      if ((arq.mime ?? doc.mime ?? '').contains('pdf')) {
        await abrirPdf(arq);
      } else if (doc.ehImagem) {
        await abrirVisualizadorMidia(
          context,
          titulo: doc.nome,
          local: arq.caminho,
          nome: doc.nome,
          mime: arq.mime ?? doc.mime ?? 'image/*',
          midia: InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.file(File(arq.caminho))),
          ),
        );
      } else {
        await compartilharArquivo(arq);
      }
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _remover(DocumentoFinanceiro doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remover documento'),
        content: Text('Remover "${doc.nome}" deste lançamento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _executar(
      () => ref
          .read(lancamentosDataSourceProvider)
          .removerDocumento(widget.d.id, doc.id),
      'Documento removido',
    );
  }

  Future<void> _anexar() async {
    final r = await abrirSheetFin<({String origem, String tipo})>(
      context,
      (_) => const _SheetAnexar(),
    );
    if (r == null || !mounted) return;
    final c = await escolherAnexo(context, r.origem);
    if (c == null || !mounted) return;
    await _executar(
      () => ref
          .read(lancamentosDataSourceProvider)
          .anexar(widget.d.id, c, r.tipo),
      'Documento anexado',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final docs = widget.d.documentos;
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Documentos',
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (_ocupado)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (widget.podeEditar)
                TextButton.icon(
                  onPressed: _anexar,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Anexar'),
                ),
            ],
          ),
          if (docs.isEmpty)
            Text(
              widget.exigeComprovante
                  ? 'Nenhum documento. Esta rubrica exige comprovante para pagar.'
                  : 'Nenhum documento anexado.',
              style: tt.bodySmall?.copyWith(
                color: widget.exigeComprovante
                    ? corAtencao
                    : cs.onSurfaceVariant,
              ),
            )
          else
            for (final doc in docs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  doc.ehImagem
                      ? Icons.image_outlined
                      : Icons.description_outlined,
                ),
                title: Text(
                  doc.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${labelTipoDocumento[doc.tipo] ?? doc.tipo}'
                  '${doc.enviadoPor != null ? ' · ${doc.enviadoPor}' : ''}'
                  '${doc.criadoEm != null ? ' · ${dataBr(doc.criadoEm)}' : ''}',
                ),
                onTap: _ocupado ? null : () => _abrir(doc),
                trailing: widget.podeEditar
                    ? IconButton(
                        tooltip: 'Remover',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: _ocupado ? null : () => _remover(doc),
                      )
                    : null,
              ),
        ],
      ),
    );
  }
}

class _SheetAnexar extends StatefulWidget {
  const _SheetAnexar();
  @override
  State<_SheetAnexar> createState() => _SheetAnexarState();
}

class _SheetAnexarState extends State<_SheetAnexar> {
  String _tipo = 'nota_fiscal';

  @override
  Widget build(BuildContext context) => FinSheetCorpo(
    titulo: 'Anexar documento',
    children: [
      DropdownButtonFormField<String>(
        initialValue: _tipo,
        decoration: const InputDecoration(labelText: 'Tipo do documento'),
        items: [
          for (final e in labelTipoDocumento.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: (v) {
          if (v != null) setState(() => _tipo = v);
        },
      ),
      const SizedBox(height: 12),
      for (final (origem, rotulo, icone) in const [
        ('camera', 'Tirar foto', Icons.photo_camera_outlined),
        ('galeria', 'Escolher da galeria', Icons.photo_library_outlined),
        ('arquivo', 'Escolher arquivo (PDF…)', Icons.attach_file_rounded),
      ])
        ListTile(
          leading: Icon(icone),
          title: Text(rotulo),
          onTap: () => Navigator.pop(context, (origem: origem, tipo: _tipo)),
        ),
    ],
  );
}
