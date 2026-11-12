import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/competencia.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/config_models.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/config_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'ceap_historico_sheet.dart';
import 'fin_estados.dart';

/// Card CEAP do painel: so aparece com esfera federal (como a web).
class PainelCeapCard extends ConsumerStatefulWidget {
  const PainelCeapCard({super.key, required this.competencia});
  final String competencia;

  @override
  ConsumerState<PainelCeapCard> createState() => _PainelCeapCardState();
}

class _PainelCeapCardState extends ConsumerState<PainelCeapCard> {
  bool _importando = false;

  Future<void> _importar() async {
    final partes = widget.competencia.split('-');
    setState(() => _importando = true);
    // Capturado antes do await: a importação (até 5 min) pode terminar depois
    // de a tela ter sido fechada, e os dados precisam recarregar do mesmo jeito.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final r = await ref
          .read(ceapDataSourceProvider)
          .importar(ano: int.parse(partes[0]), mes: int.parse(partes[1]));
      container.invalidate(importacoesCeapProvider);
      financeiroAtualizadoNoContainer(container);
      if (!mounted) return;
      final erro = r.importacao.erro;
      avisar(
        context,
        erro != null
            ? 'Importação com erro: $erro'
            : 'CEAP importada: ${resumoImportacao(r)}',
        erro: erro != null,
      );
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        // O proxy desistiu, mas a importação segue no servidor.
        container.invalidate(importacoesCeapProvider);
        financeiroAtualizadoNoContainer(container);
        if (mounted) {
          avisar(
            context,
            'A importação continua no servidor. Atualizando em instantes…',
          );
          financeiroAtualizadoDepois(context);
          Timer(
            const Duration(seconds: 8),
            () => container.invalidate(importacoesCeapProvider),
          );
        }
      } else if (mounted) {
        avisar(context, mensagemErro(e), erro: true);
      }
    } finally {
      if (mounted) setState(() => _importando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(financeiroConfigProvider).valueOrNull;
    if (!mostrarCardCeap(config)) return const SizedBox.shrink();
    final pode = ref.watch(temPermissaoProvider(Permissoes.financasConfig));
    final configurado = config!.ceapIdDeputado != null;
    final historico = configurado ? ref.watch(importacoesCeapProvider) : null;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FinCartao(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_download_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'CEAP (Câmara dos Deputados)',
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (!configurado)
              Text(
                pode
                    ? 'Informe o deputado nas configurações (CEAP) para importar as despesas da cota.'
                    : 'O deputado ainda não foi informado nas configurações de Finanças.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              )
            else
              historico!.when(
                loading: () => const LinearProgressIndicator(minHeight: 2),
                error: (e, _) => Text(mensagemErro(e), style: tt.bodySmall),
                data: (h) => Text(
                  h.isEmpty ? 'Nenhuma importação ainda.' : _ultima(h.first),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            if (_importando)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Importando da API da Câmara… pode levar alguns minutos. Mantenha o app aberto.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (!configurado && pode)
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push('/home/financeiro/configuracoes'),
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text('Abrir configurações'),
                  ),
                if (configurado && pode)
                  FilledButton.tonalIcon(
                    onPressed: _importando ? null : _importar,
                    icon: _importando
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      'Importar CEAP de ${rotuloCompetencia(widget.competencia)}',
                    ),
                  ),
                if (configurado)
                  TextButton.icon(
                    onPressed: () => abrirHistoricoCeap(context),
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: const Text('Histórico'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _ultima(ImportacaoCeap i) {
    final base =
        'Última importação: ${i.registrosLidos} lidos · ${i.criados} novos · '
        '${i.conciliados} conciliados';
    return i.erro != null ? '$base · erro: ${i.erro}' : base;
  }
}
