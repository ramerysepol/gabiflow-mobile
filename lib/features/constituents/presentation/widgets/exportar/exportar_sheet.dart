import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_filters.dart';
import '../../../domain/exportacao_opcoes.dart';
import '../../providers/constituent_provider.dart';
import '../../providers/ferramentas_provider.dart';
import 'opcoes_exportacao_form.dart';

Future<void> abrirExportacao(
  BuildContext context, {
  required ConstituentFilters filtros,
  required String? busca,
  required int total,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _ExportarSheet(filtros: filtros, busca: busca, total: total),
  );
}

class _ExportarSheet extends ConsumerStatefulWidget {
  const _ExportarSheet({
    required this.filtros,
    required this.busca,
    required this.total,
  });

  final ConstituentFilters filtros;
  final String? busca;
  final int total;

  @override
  ConsumerState<_ExportarSheet> createState() => _ExportarSheetState();
}

class _ExportarSheetState extends ConsumerState<_ExportarSheet> {
  OpcoesExportacao _o = const OpcoesExportacao();
  final _nome = TextEditingController();
  final _titulo = TextEditingController();
  bool _gerando = false;

  @override
  void dispose() {
    _nome.dispose();
    _titulo.dispose();
    super.dispose();
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _exportar() async {
    if (widget.total == 0) {
      _msg('Não há registros para exportar com os filtros aplicados.');
      return;
    }
    if (_o.colunas.isEmpty) {
      _msg('Selecione pelo menos uma coluna.');
      return;
    }
    final consulta = converterFiltrosParaWeb(
      widget.filtros,
      busca: widget.busca,
    );
    final opcoes = _o.copyWith(titulo: _titulo.text);
    final nome = nomeArquivoExportacao(
      _nome.text,
      opcoes.formato,
      DateTime.now(),
    );
    final caixa = context.findRenderObject() as RenderBox?;
    final origem = caixa == null
        ? null
        : caixa.localToGlobal(Offset.zero) & caixa.size;
    setState(() => _gerando = true);
    try {
      final arquivo = await ref
          .read(municipeFerramentasProvider)
          .exportar(
            montarCorpoExportacao(
              opcoes: opcoes,
              consulta: consulta,
              nomeArquivo: nome,
            ),
            nome,
          );
      if (!mounted) return;
      if (consulta.avisos.isNotEmpty) _msg(consulta.avisos.join(' '));
      if (opcoes.formato == FormatoExportacao.pdf) {
        await abrirPdf(arquivo);
      } else {
        await compartilharArquivo(arquivo, assunto: nome, origem: origem);
      }
    } on ArquivoRemotoException catch (e) {
      if (mounted) _msg(e.mensagem);
    } catch (e) {
      if (mounted) _msg(mensagemAmigavelMunicipe(e));
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aviso = converterFiltrosParaWeb(widget.filtros).avisos;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Exportar ${widget.total} munícipe${widget.total == 1 ? '' : 's'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (aviso.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        aviso.join(' '),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  OpcoesExportacaoForm(
                    opcoes: _o,
                    nomeController: _nome,
                    tituloController: _titulo,
                    onChanged: (n) => setState(() => _o = n),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _gerando ? null : _exportar,
                icon: _gerando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(_gerando ? 'Gerando...' : 'Exportar'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
