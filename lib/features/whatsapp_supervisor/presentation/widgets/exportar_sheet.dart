import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/providers/core_providers.dart';
import 'confirmacao.dart';

Future<void> mostrarExportar(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ExportarSheet(),
    );

const _statusOpcoes = [
  ('all', 'Todos'),
  ('waiting', 'Aguardando'),
  ('active', 'Ativas'),
  ('closed', 'Encerradas'),
];

String _dia(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Exporta CSV (ou JSON) das conversas e abre a folha de compartilhar.
class _ExportarSheet extends ConsumerStatefulWidget {
  const _ExportarSheet();
  @override
  ConsumerState<_ExportarSheet> createState() => _State();
}

class _State extends ConsumerState<_ExportarSheet> {
  String _status = 'all';
  String _formato = 'csv';
  DateTimeRange? _periodo;
  bool _baixando = false;

  Future<void> _escolherPeriodo() async {
    final agora = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(agora.year - 3),
      lastDate: agora,
      initialDateRange: _periodo,
    );
    if (r != null) setState(() => _periodo = r);
  }

  Future<void> _baixar() async {
    final box = context.findRenderObject() as RenderBox?;
    final origem = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _baixando = true);
    try {
      final hoje = _dia(DateTime.now());
      final f = await ArquivoRemoto(ref.read(apiClientProvider)).baixar(
        '/api/whatsapp/supervisor/export',
        query: {
          'format': _formato,
          if (_status != 'all') 'status': _status,
          if (_periodo != null) 'from_date': _dia(_periodo!.start),
          if (_periodo != null) 'to_date': '${_dia(_periodo!.end)}T23:59:59',
        },
        nomeSugerido: 'supervisor-conversas-$hoje.$_formato',
      );
      await compartilharArquivo(
        f,
        assunto: 'Conversas do supervisor',
        origem: origem,
      );
    } on ArquivoRemotoException catch (e) {
      if (mounted) avisar(context, e.mensagem);
    } catch (e) {
      if (mounted) avisarErro(context, e);
    } finally {
      if (mounted) setState(() => _baixando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _periodo;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Exportar conversas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'Até 10.000 conversas, da mais nova para a mais antiga. A exportação fica registrada na auditoria.',
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final (v, r) in _statusOpcoes)
                DropdownMenuItem(value: v, child: Text(r)),
            ],
            onChanged: (v) => setState(() => _status = v ?? _status),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range_outlined),
            label: Text(
              p == null
                  ? 'Período: todo o histórico'
                  : 'Criadas de ${_dia(p.start)} a ${_dia(p.end)}',
            ),
            onPressed: _escolherPeriodo,
          ),
          if (p != null)
            TextButton(
              onPressed: () => setState(() => _periodo = null),
              child: const Text('Limpar período'),
            ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'csv', label: Text('CSV')),
              ButtonSegment(value: 'json', label: Text('JSON')),
            ],
            selected: {_formato},
            onSelectionChanged: (s) => setState(() => _formato = s.first),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: _baixando
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share_rounded),
              label: Text(_baixando ? 'Gerando...' : 'Baixar e compartilhar'),
              onPressed: _baixando ? null : _baixar,
            ),
          ),
        ],
      ),
    );
  }
}
