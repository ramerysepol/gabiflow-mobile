import 'package:flutter/material.dart';

import '../../data/models/lancamento_models.dart';
import '../../domain/formatos.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

IconData _icone(String tipo) => switch (tipo) {
  'criado' => Icons.add_circle_outline,
  'status' => Icons.swap_horiz_rounded,
  'documento' => Icons.attach_file_rounded,
  'importacao' => Icons.cloud_download_outlined,
  'conciliacao' => Icons.merge_type_rounded,
  'fechamento' => Icons.lock_outline,
  'reabertura' => Icons.lock_open_outlined,
  _ => Icons.edit_outlined,
};

Color _cor(EventoFinanceiro e) {
  if (e.forcado) return corEstouro;
  return switch (e.tipo) {
    'criado' => corInfo,
    'status' => corInfo,
    'importacao' || 'conciliacao' => corEstorno,
    'fechamento' => corOk,
    'reabertura' => corAtencao,
    _ => corNeutra,
  };
}

/// Linha do tempo do lancamento (mais recente primeiro).
class DetalheTimeline extends StatelessWidget {
  const DetalheTimeline({super.key, required this.eventos});
  final List<EventoFinanceiro> eventos;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final ordenados = [...eventos]
      ..sort((a, b) => (b.criadoEm ?? '').compareTo(a.criadoEm ?? ''));
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Linha do tempo',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (ordenados.isEmpty)
            Text('Nenhum evento registrado.', style: tt.bodySmall)
          else
            for (final e in ordenados)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: _cor(e).withValues(alpha: 0.15),
                      child: Icon(
                        e.forcado
                            ? Icons.warning_amber_rounded
                            : _icone(e.tipo),
                        size: 15,
                        color: _cor(e),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                if (e.autor != null)
                                  TextSpan(
                                    text: '${e.autor} ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                TextSpan(text: e.descricao),
                                if (e.forcado)
                                  const TextSpan(
                                    text: ' · teto excedido (confirmado)',
                                    style: TextStyle(
                                      color: corEstouro,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                            style: tt.bodyMedium,
                          ),
                          if (e.motivo != null)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(e.motivo!, style: tt.bodySmall),
                            ),
                          Text(
                            _quando(e.criadoEm),
                            style: tt.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _quando(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${dataBr(iso == null ? null : dataIso(d))} ${d2(d.hour)}:${d2(d.minute)}';
  }
}
