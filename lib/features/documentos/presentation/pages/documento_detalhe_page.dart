import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../../demands/presentation/providers/documentos_providers.dart';
import '../../data/documento_modelos.dart';
import '../../data/mensagem_erro.dart';
import '../../domain/documento_corpos.dart';
import '../../domain/documento_vocab.dart';
import '../providers/documentos_geral_providers.dart';
import '../widgets/documento_acoes.dart';

/// Detalhe do documento (/home/documentos/:id): ver, editar, corrigir
/// português, PDF, exportar e excluir.
class DocumentoDetalhePage extends ConsumerStatefulWidget {
  const DocumentoDetalhePage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<DocumentoDetalhePage> createState() => _State();
}

class _State extends ConsumerState<DocumentoDetalhePage> {
  final _titulo = TextEditingController();
  final _texto = TextEditingController();
  bool _editando = false, _ocupado = false;
  String? _fase;

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  void _aviso(String m) => ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(m)));

  Rect _origem() {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? Rect.zero : box.localToGlobal(Offset.zero) & box.size;
  }

  void _editar(DocumentoDetalhe d) {
    _titulo.text = d.titulo;
    _texto.text = d.conteudo;
    setState(() => _editando = true);
  }

  Future<void> _salvar() async {
    if (_titulo.text.trim().isEmpty || _texto.text.trim().isEmpty) {
      _aviso('Título e texto não podem ficar vazios.');
      return;
    }
    setState(() {
      _ocupado = true;
      _fase = 'Salvando...';
    });
    try {
      final original = ref
          .read(detalheDocumentoProvider(widget.id))
          .valueOrNull;
      final corpo = corpoEditar(
        titulo: _titulo.text,
        conteudo: _texto.text,
        tituloOriginal: original?.titulo,
        conteudoOriginal: original?.conteudo,
      );
      if (corpo.isEmpty) {
        setState(() => _editando = false);
        _aviso('Nenhuma alteração para salvar.');
        return;
      }
      await ref
          .read(documentosGeralDataSourceProvider)
          .editar(widget.id, corpo);
      ref.invalidate(detalheDocumentoProvider(widget.id));
      if (!mounted) return;
      setState(() => _editando = false);
      _aviso('Documento atualizado.');
    } catch (e) {
      if (mounted) _aviso(mensagemDoErro(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _corrigir() async {
    setState(() {
      _ocupado = true;
      _fase = 'Corrigindo o português...';
    });
    final ds = ref.read(documentosGeralDataSourceProvider);
    try {
      final t = await ds
          .corrigirPortugues(_titulo.text.trim())
          .catchError((_) => _titulo.text);
      if (t.trim().isNotEmpty && t.length <= _titulo.text.length * 1.5 + 10)
        _titulo.text = t.trim();
      final corpo = await ds.corrigirTexto(_texto.text);
      if (!mounted) return;
      _texto.text = corpo;
      _aviso('Correção aplicada. Revise e toque em Salvar.');
    } catch (e) {
      if (mounted) _aviso(mensagemCorrecao(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _excluir(DocumentoDetalhe d) async {
    if (!await confirmarExclusao(context, d.titulo) || !mounted) return;
    try {
      await ref.read(documentosGeralDataSourceProvider).excluir(d.id);
      if (!mounted) return;
      _aviso('Documento excluído.');
      context.pop(true);
    } catch (e) {
      if (mounted) _aviso(mensagemDoErro(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(moduloHabilitadoProvider(Modulos.documentos)) ||
        !ref.watch(temPermissaoProvider(Permissoes.documentosListar))) {
      return const SemPermissao(titulo: 'Documento');
    }
    final det = ref.watch(detalheDocumentoProvider(widget.id));
    final pEditar = ref.watch(temPermissaoProvider(PermissoesDocumento.editar));
    final pExcluir = ref.watch(
      temPermissaoProvider(PermissoesDocumento.excluir),
    );
    final d = det.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar documento' : 'Documento'),
        actions: [
          PdfAcaoButton(
            tooltip: 'Abrir PDF',
            nomeArquivo: 'documento-${widget.id}.pdf',
            gerar: () =>
                ref.read(documentosDataSourceProvider).baixarPdf(widget.id),
          ),
          if (d != null && !_editando)
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'editar':
                    _editar(d);
                  case 'pdf':
                    compartilharPdfDocumento(context, ref, d.id, _origem());
                  case 'docx':
                    exportarDocumentoDocx(context, ref, d, _origem());
                  case 'txt':
                    exportarDocumento(context, ref, d, _origem());
                  case 'excluir':
                    _excluir(d);
                }
              },
              itemBuilder: (_) => [
                if (pEditar)
                  const PopupMenuItem(
                    value: 'editar',
                    child: Text('Editar texto'),
                  ),
                const PopupMenuItem(
                  value: 'pdf',
                  child: Text('Compartilhar PDF'),
                ),
                const PopupMenuItem(
                  value: 'docx',
                  child: Text('Exportar Word (.docx)'),
                ),
                const PopupMenuItem(
                  value: 'txt',
                  child: Text('Exportar texto (.txt)'),
                ),
                if (pExcluir)
                  const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
              ],
            ),
        ],
      ),
      body: det.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(mensagemDoErro(e), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(detalheDocumentoProvider(widget.id)),
                  child: const Text('Tentar de novo'),
                ),
              ],
            ),
          ),
        ),
        data: (doc) => _editando ? _edicao() : _leitura(doc),
      ),
    );
  }

  Widget _edicao() => SafeArea(
    child: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _titulo,
                decoration: const InputDecoration(labelText: 'Título'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _texto,
                minLines: 14,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Texto do documento',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _ocupado ? null : _corrigir,
                  icon: const Icon(Icons.spellcheck),
                  label: const Text('Corrigir português com IA'),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              TextButton(
                onPressed: _ocupado
                    ? null
                    : () => setState(() => _editando = false),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _ocupado ? null : _salvar,
                  icon: _ocupado
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_ocupado ? (_fase ?? 'Aguarde...') : 'Salvar'),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _leitura(DocumentoDetalhe d) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final eleitor = d.eleitorId;
    final demandaId = d.demandaId;
    final podeVerDemanda = ref.watch(
      temPermissaoProvider(Permissoes.demandasListar),
    );
    final podeVerMunicipe = ref.watch(
      temPermissaoProvider(Permissoes.eleitoresListar),
    );
    final meta = [
      rotuloTipo(d.tipo),
      if (d.numero != null) 'nº ${d.numero}',
      if (rotuloStatus(d.status).isNotEmpty) rotuloStatus(d.status),
      if (d.criadoEm != null) 'Criado em ${formatarData(d.criadoEm)}',
      if (d.atualizadoEm != null && d.atualizadoEm != d.criadoEm)
        'Atualizado em ${formatarData(d.atualizadoEm)}',
    ].join(' · ');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(d.titulo, style: tt.titleLarge),
        const SizedBox(height: 4),
        Text(meta, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        if (demandaId != null || eleitor != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              children: [
                if (demandaId != null && podeVerDemanda)
                  ActionChip(
                    avatar: const Icon(Icons.assignment_outlined, size: 18),
                    label: const Text('Ver demanda'),
                    onPressed: () => context.push('/home/demands/$demandaId'),
                  ),
                if (eleitor != null && podeVerMunicipe)
                  ActionChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: const Text('Ver munícipe'),
                    onPressed: () =>
                        context.push('/home/constituents/$eleitor'),
                  ),
              ],
            ),
          ),
        const Divider(height: 28),
        SelectableText(
          d.conteudo.isEmpty ? 'Sem conteúdo.' : d.conteudo,
          style: tt.bodyMedium?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
