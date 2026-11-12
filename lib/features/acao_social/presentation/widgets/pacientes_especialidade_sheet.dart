import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/acao_social_models.dart';
import '../providers/acao_social_providers.dart';
import 'acao_social_widgets.dart';
import 'exportar_atendimentos_botoes.dart';

/// Pacientes atendidos numa especialidade (toque no card da aba Vagas),
/// com exportacao CSV/Excel — equivale ao dialogo "Pacientes Atendidos" do
/// painel. Usa os atendimentos ja carregados do evento (mesma rota
/// GET /atendimentos, filtrada por especialidade e sem cancelados).
class PacientesEspecialidadeSheet extends ConsumerWidget {
  const PacientesEspecialidadeSheet({
    super.key,
    required this.eventoId,
    required this.especialidade,
  });

  final String eventoId;
  final EspecialidadeEvento especialidade;

  static Future<void> mostrar(
    BuildContext context, {
    required String eventoId,
    required EspecialidadeEvento especialidade,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => PacientesEspecialidadeSheet(
        eventoId: eventoId,
        especialidade: especialidade,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(atendimentosEventoProvider(eventoId));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, scroll) {
        final lista = (async.valueOrNull ?? const <Atendimento>[])
            .where((a) => a.especialidadeId == especialidade.id && !a.cancelado)
            .toList(growable: false);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pacientes atendidos — ${especialidade.nome}',
                    style: tt.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${lista.length} paciente(s)',
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SlotStatusBadge(
                        total: especialidade.totalVagas,
                        utilizadas: especialidade.vagasUtilizadas,
                        compacto: true,
                      ),
                    ],
                  ),
                  if (lista.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ExportarAtendimentosBotoes(
                        eventoId: eventoId,
                        especialidadeId: especialidade.id,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: AppSpacing.lg),
            Expanded(
              child: async.isLoading && lista.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : lista.isEmpty
                  ? Center(
                      child: Text(
                        'Nenhum paciente atendido nesta especialidade.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scroll,
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) =>
                          _Linha(atendimento: lista[i], eventoId: eventoId),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.atendimento, required this.eventoId});

  final Atendimento atendimento;
  final String eventoId;

  @override
  Widget build(BuildContext context) {
    final a = atendimento;
    return ListTile(
      title: Text(a.pacienteNome ?? '—'),
      subtitle: Text(
        [
          formatarTelefone(a.pacienteTelefone),
          formatarDataHora(a.dataAtendimento),
        ].where((s) => s.isNotEmpty && s != '—').join(' · '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusChip(
            rotulo: rotuloStatusAtendimento(a.status),
            cor: corStatusAtendimento(a.status),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
      onTap: () {
        Navigator.of(context).pop();
        context.push('/home/acao-social/evento/$eventoId/ficha/${a.eleitorId}');
      },
    );
  }
}
