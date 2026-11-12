import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../domain/exportacao_atendimentos.dart';
import '../providers/acao_social_providers.dart';
import '../providers/gestao_providers.dart';

/// Botoes CSV / Excel: baixam /atendimentos/export e abrem o compartilhar.
/// [especialidadeId] nulo exporta o evento todo (o painel exporta por
/// especialidade; sem filtro a rota aceita igualmente).
class ExportarAtendimentosBotoes extends ConsumerStatefulWidget {
  const ExportarAtendimentosBotoes({
    super.key,
    required this.eventoId,
    this.especialidadeId,
  });

  final String eventoId;
  final String? especialidadeId;

  @override
  ConsumerState<ExportarAtendimentosBotoes> createState() =>
      _ExportarAtendimentosBotoesState();
}

class _ExportarAtendimentosBotoesState
    extends ConsumerState<ExportarAtendimentosBotoes> {
  FormatoExportacao? _emAndamento;

  Future<void> _exportar(FormatoExportacao formato) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origem = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _emAndamento = formato);
    try {
      final arquivo = await ref
          .read(acaoSocialGestaoDataSourceProvider)
          .exportarAtendimentos(
            eventoId: widget.eventoId,
            especialidadeId: widget.especialidadeId,
            formato: formato,
          );
      await compartilharArquivo(
        arquivo,
        assunto: 'Atendimentos',
        origem: origem,
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(mensagemErroAcaoSocial(e))),
      );
    } finally {
      if (mounted) setState(() => _emAndamento = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final f in FormatoExportacao.values) ...[
          OutlinedButton.icon(
            onPressed: _emAndamento != null ? null : () => _exportar(f),
            icon: _emAndamento == f
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    f == FormatoExportacao.csv
                        ? Icons.description_outlined
                        : Icons.table_chart_outlined,
                    size: 18,
                  ),
            label: Text(f.rotulo),
          ),
          if (f != FormatoExportacao.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}
