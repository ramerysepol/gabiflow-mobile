import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_filters.dart';
import '../../../domain/etiquetas_modelo.dart';
import '../../providers/constituent_provider.dart';
import '../../providers/ferramentas_provider.dart';

/// Gera etiquetas de endereçamento. Com [idsSelecionados] usa só esses
/// munícipes; sem eles, usa todo o resultado do filtro atual.
Future<void> abrirEtiquetas(
  BuildContext context, {
  required ConstituentFilters filtros,
  required String? busca,
  List<int>? idsSelecionados,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EtiquetasSheet(
      filtros: filtros,
      busca: busca,
      idsSelecionados: idsSelecionados,
    ),
  );
}

class _EtiquetasSheet extends ConsumerStatefulWidget {
  const _EtiquetasSheet({
    required this.filtros,
    required this.busca,
    required this.idsSelecionados,
  });

  final ConstituentFilters filtros;
  final String? busca;
  final List<int>? idsSelecionados;

  @override
  ConsumerState<_EtiquetasSheet> createState() => _EtiquetasSheetState();
}

class _EtiquetasSheetState extends ConsumerState<_EtiquetasSheet> {
  String? _modelo;
  bool _gerando = false;
  String? _erro;

  Future<void> _gerar(List<ModeloEtiqueta> modelos) async {
    final id = _modelo ?? (modelos.isNotEmpty ? modelos.first.id : 'default');
    setState(() {
      _gerando = true;
      _erro = null;
    });
    try {
      List<int>? ids = widget.idsSelecionados;
      ids ??= await ref
          .read(constituentDataSourceProvider)
          .resolverIds(
            search: widget.busca,
            filters: widget.filtros,
            maximo: maximoEtiquetas,
          );
      if (ids == null) {
        setState(
          () => _erro =
              'O filtro tem mais de $maximoEtiquetas munícipes. Refine o filtro para gerar as etiquetas.',
        );
        return;
      }
      if (ids.isEmpty) {
        setState(() => _erro = 'Nenhum munícipe para gerar etiquetas.');
        return;
      }
      if (ids.length > maximoEtiquetas) {
        setState(
          () =>
              _erro = 'Selecione no máximo $maximoEtiquetas munícipes por vez.',
        );
        return;
      }
      final arquivo = await ref
          .read(municipeFerramentasProvider)
          .gerarEtiquetas(ids, id);
      if (!mounted) return;
      await abrirPdf(arquivo);
    } on ArquivoRemotoException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } catch (e) {
      if (mounted) setState(() => _erro = mensagemAmigavelMunicipe(e));
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modelos = ref.watch(modelosEtiquetaProvider);
    final n = widget.idsSelecionados?.length;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gerar etiquetas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            n == null
                ? 'Para todo o resultado do filtro atual.'
                : 'Para $n munícipe${n == 1 ? '' : 's'} selecionado${n == 1 ? '' : 's'}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          modelos.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(mensagemAmigavelMunicipe(e)),
            data: (lista) => lista.isEmpty
                ? const Text(
                    'Nenhum modelo de etiqueta ativo. Será usado o modelo padrão (Pimaco 6181).',
                  )
                : DropdownButtonFormField<String>(
                    initialValue: _modelo ?? lista.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Modelo de etiqueta',
                    ),
                    items: [
                      for (final m in lista)
                        DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            m.detalhe.isEmpty
                                ? m.nome
                                : '${m.nome} (${m.detalhe})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _modelo = v),
                  ),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _gerando || modelos.isLoading
                  ? null
                  : () => _gerar(modelos.valueOrNull ?? const []),
              icon: _gerando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print_rounded),
              label: Text(_gerando ? 'Gerando PDF...' : 'Gerar PDF'),
            ),
          ),
        ],
      ),
    );
  }
}
