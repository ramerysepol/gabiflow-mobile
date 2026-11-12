import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/config_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import '../providers/emendas_providers.dart';
import '../providers/envelopes_providers.dart';
import 'emendas_comuns.dart';
import 'importar_acao.dart';

/// Última importação do Portal da Transparência + "Importar agora".
class PainelImportacaoCard extends ConsumerStatefulWidget {
  const PainelImportacaoCard({super.key});

  @override
  ConsumerState<PainelImportacaoCard> createState() => _State();
}

class _State extends ConsumerState<PainelImportacaoCard> {
  bool _importando = false;

  Future<void> _importar() async {
    setState(() => _importando = true);
    final ano = ref.read(painelFiltroProvider).ano;
    try {
      await importarComConfirmacao(context, ref, ano: ano);
    } finally {
      if (mounted) setState(() => _importando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final config = ref.watch(configEmendasProvider);
    final imps = ref.watch(importacoesEmendasProvider);
    final podeImportar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final chave = config.valueOrNull?.chaveConfigurada;
    final ultima = imps.valueOrNull?.firstOrNull;
    return CartaoSecao(
      titulo: 'Portal da Transparência',
      icone: Icons.cloud_download_outlined,
      acao: IconButton(
        tooltip: 'Configurar importação',
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => context.push('/home/emendas/configuracoes'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (chave == false)
            Text(
              'Sem chave do Portal configurada. A execução das emendas federais '
              '(empenho, liquidação, pagamento) pode ser importada automaticamente.',
              style: mutado,
            )
          else if (imps.isLoading && ultima == null)
            Text('Carregando…', style: mutado)
          else if (ultima == null)
            Text('Nenhuma importação ainda.', style: mutado)
          else
            _Resumo(i: ultima),
          if (podeImportar && chave == true) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _importando ? null : _importar,
              icon: _importando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: Text(_importando ? 'Importando…' : 'Importar agora'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.i});
  final ImportacaoEmendas i;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final quando = i.concluidoEm ?? i.iniciadoEm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Última: ${tempoRelativo(quando)}'
          '${i.ano != null ? ' · ano ${i.ano}' : ''}'
          '${i.manual ? ' · manual' : ' · automática'}'
          ' (${formatarDataHora(quando)})',
          style: tt.bodySmall,
        ),
        if (i.erro != null)
          Text(
            'Falhou: ${i.erro}',
            style: tt.bodySmall?.copyWith(color: cs.error),
          )
        else
          Text(
            '${i.registrosLidos} registros lidos · ${i.destinacoesNovas} novas · '
            '${i.destinacoesAtualizadas} atualizadas',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );
  }
}
