import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../data/models/config_models.dart';
import '../../domain/formatos.dart';
import '../providers/financeiro_gestao_providers.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';
import 'fin_sheet.dart';

/// Historico das importacoes CEAP (mais recentes primeiro).
Future<void> abrirHistoricoCeap(BuildContext context) =>
    abrirSheetFin<void>(context, (_) => const _HistoricoCeap());

class _HistoricoCeap extends ConsumerWidget {
  const _HistoricoCeap();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(importacoesCeapProvider);
    return FinSheetCorpo(
      titulo: 'Importações CEAP',
      subtitulo: 'Despesas da cota importadas da API da Câmara',
      children: [
        h.when(
          loading: () => const FinCarregando(blocos: 2, altura: 70),
          error: (e, _) => FinErro(
            erro: e,
            onTentar: () => ref.invalidate(importacoesCeapProvider),
          ),
          data: (lista) => lista.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('Nenhuma importação ainda.')),
                )
              : Column(children: [for (final i in lista.take(30)) _Linha(i)]),
        ),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.i);
  final ImportacaoCeap i;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final ref = (i.ano != null && i.mes != null)
        ? rotuloCompetencia('${i.ano}-${i.mes.toString().padLeft(2, '0')}')
        : (i.ano != null ? '${i.ano}' : 'Ano todo');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        i.erro != null
            ? Icons.error_outline_rounded
            : Icons.check_circle_outline_rounded,
        color: i.erro != null ? corEstouro : corOk,
      ),
      title: Text('$ref · iniciada em ${dataBr(i.iniciadoEm)}'),
      subtitle: Text(
        '${i.registrosLidos} lidos · ${i.criados} novos · ${i.conciliados} conciliados'
        '${i.erro != null ? '\nErro: ${i.erro}' : ''}',
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
    );
  }
}
